import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/loop_player.dart';
import '../audio/microphone.dart';
import '../audio/pitch_detector.dart';
import '../audio/pitch_smoother.dart';
import '../audio/pitch_tracker.dart';
import '../audio/tone.dart';
import '../music/note.dart';
import 'settings.dart';

final microphoneProvider = Provider<Microphone>((ref) {
  final microphone = DeviceMicrophone();
  ref.onDispose(microphone.dispose);
  return microphone;
});

/// Plays the reference notes, those of the tuning fork too.
final tonePlayerProvider = Provider<LoopPlayer>((ref) => SoLoudLoopPlayer());

/// Samples to analyse at once: the lowest strings (bass, double bass) last
/// longer per period and need twice as many.
int windowSizeFor(List<Note> strings) =>
    strings.any((note) => note.frequency() < 60) ? 8192 : 4096;

enum TunerStatus { stopped, starting, listening }

/// What is heard, compared with the string (or note) to reach.
@immutable
class Reading {
  const Reading({
    required this.frequency,
    required this.target,
    required this.cents,
    required this.inTune,
    this.held = false,
    this.string,
  });

  final double frequency;
  final Note target;

  /// Distance to [target], in hundredths of a semitone; negative: too low.
  final double cents;

  /// Index of the string in the tuning, null for the chromatic tuner.
  final int? string;

  /// Close enough for the ear not to hear the difference.
  static const tolerance = 5.0;

  /// Once in tune, a reading stays so until it is this far: the advice does
  /// not flicker at the limit.
  static const looseTolerance = 7.0;

  final bool inTune;

  /// The sound is over, this is its last value.
  final bool held;
}

@immutable
class TunerState {
  const TunerState({
    this.status = TunerStatus.stopped,
    this.problem,
    this.reading,
    this.measure,
    this.selectedString,
    this.tuned = const {},
    this.playing,
    this.toneFailed = false,
  });

  final TunerStatus status;

  /// Why the microphone did not start.
  final MicrophoneProblem? problem;

  /// Null when nothing is played.
  final Reading? reading;

  /// [reading] as shown in figures: it changes a few times a second only, to
  /// be readable.
  final Reading? measure;

  /// String chosen by hand; null to recognise the one being played.
  final int? selectedString;

  /// Strings that stayed in tune for a moment.
  final Set<int> tuned;

  /// Reference note being played.
  final Note? playing;

  /// The reference note could not be played.
  final bool toneFailed;

  TunerState copyWith({
    TunerStatus? status,
    MicrophoneProblem? Function()? problem,
    Reading? Function()? reading,
    Reading? measure,
    int? Function()? selectedString,
    Set<int>? tuned,
    Note? Function()? playing,
    bool? toneFailed,
  }) =>
      TunerState(
        status: status ?? this.status,
        problem: problem != null ? problem() : this.problem,
        reading: reading != null ? reading() : this.reading,
        // Never shown without a reading.
        measure: reading != null && reading() == null
            ? null
            : measure ?? this.measure,
        selectedString:
            selectedString != null ? selectedString() : this.selectedString,
        tuned: tuned ?? this.tuned,
        playing: playing != null ? playing() : this.playing,
        toneFailed: toneFailed ?? this.toneFailed,
      );
}

final tunerProvider =
    NotifierProvider<TunerController, TunerState>(TunerController.new);

class TunerController extends Notifier<TunerState> {
  /// Readings in tune in a row before a string counts as tuned (about half a
  /// second).
  static const _steadyReadings = 12;

  /// Readings between two changes of the figures (about a third of a second).
  static const _measureReadings = 14;

  static const _hopSize = 1024;

  StreamSubscription<Uint8List>? _subscription;
  PitchTracker? _tracker;
  PitchSmoother? _smoother;
  int _trackerRate = 0;
  int _steady = 0;
  int? _steadyString;
  int _sinceMeasure = 0;

  /// Last start or stop asked for: a slower, older one gives up.
  int _request = 0;

  /// The microphone is off only while the reference note plays.
  bool _resumeAfterTone = false;

  /// The string was chosen by the reference note, not by the user.
  bool _autoAfterTone = false;

  List<Note> get _strings =>
      ref.read(selectionProvider).tuning?.strings ?? const [];

  @override
  TunerState build() {
    // Kept here: the ref can no longer be read while disposing.
    final microphone = ref.watch(microphoneProvider);
    final player = ref.watch(tonePlayerProvider);
    ref
      ..listen(selectionProvider, (_, _) => _onSelectionChanged())
      ..listen(a4Provider, (_, _) => _onA4Changed())
      ..onDispose(() {
        _request++;
        _subscription?.cancel();
        microphone.stop().ignore();
        player.stop().ignore();
      });
    return const TunerState();
  }

  /// Listens right away when the microphone was allowed before.
  Future<void> startIfAllowed() async {
    final request = _request;
    final bool allowed;
    try {
      allowed = await ref.read(microphoneProvider).isAllowed();
    } catch (_) {
      return;
    }
    if (allowed && request == _request && ref.mounted) await start();
  }

  Future<void> start() async {
    if (state.status != TunerStatus.stopped) return;
    if (state.playing != null) await _stopTone();
    final request = ++_request;
    state = state.copyWith(
      status: TunerStatus.starting,
      problem: () => null,
    );
    final microphone = ref.read(microphoneProvider);
    try {
      final stream = await microphone.start();
      if (request != _request) {
        // Stopped meanwhile: let the microphone go, unless a newer start is
        // about to take it over.
        stream.listen(null).cancel().ignore();
        if (!ref.mounted || state.status == TunerStatus.stopped) {
          await microphone.stop();
        }
        return;
      }
      _tracker = null;
      _subscription = stream.listen(
        _onSound,
        onError: (Object _) => _onMicrophoneLost(request),
        onDone: () => _onMicrophoneLost(request),
      );
      state = state.copyWith(status: TunerStatus.listening);
    } on MicrophoneException catch (error) {
      if (request != _request) return;
      debugPrint('$error');
      state = state.copyWith(
        status: TunerStatus.stopped,
        problem: () => error.problem,
      );
    }
  }

  Future<void> stop() async {
    _request++;
    _resumeAfterTone = false;
    state = state.copyWith(status: TunerStatus.stopped, reading: () => null);
    // Not awaited: a start asked for right after must reach the microphone
    // after this stop.
    _subscription?.cancel().ignore();
    _subscription = null;
    _resetSteady();
    await ref.read(microphoneProvider).stop();
  }

  void _onMicrophoneLost(int request) {
    if (request != _request) return;
    _subscription = null;
    _request++;
    state = state.copyWith(
      status: TunerStatus.stopped,
      problem: () => MicrophoneProblem.unavailable,
      reading: () => null,
    );
  }

  /// Chooses the string to tune, or null to recognise the one being played.
  Future<void> selectString(int? index) async {
    _resetSteady();
    _autoAfterTone = false;
    state = state.copyWith(
      selectedString: () => index,
      reading: () => null,
    );
    // The reference note follows the string.
    if (state.playing != null && index != null) {
      await _playTone(_strings[index]);
    }
  }

  /// Starts or stops the reference note: the selected string, the first one
  /// when none is, or A4 for the chromatic tuner.
  Future<void> toggleTone() async {
    if (state.playing != null) {
      final resume = _resumeAfterTone;
      await _stopTone();
      if (resume && ref.mounted) await start();
      return;
    }
    final strings = _strings;
    if (strings.isEmpty) return _playTone(const Note(69));
    _autoAfterTone = state.selectedString == null;
    final index = state.selectedString ?? 0;
    state = state.copyWith(selectedString: () => index);
    await _playTone(strings[index]);
  }

  Future<void> _playTone(Note note) async {
    // The tuner must not listen to its own note.
    if (state.status != TunerStatus.stopped) {
      await stop();
      if (!ref.mounted) return;
      _resumeAfterTone = true;
    }
    state = state.copyWith(playing: () => note, toneFailed: false);
    final a4 = ref.read(a4Provider).toDouble();
    try {
      await ref
          .read(tonePlayerProvider)
          .play(toneWav(note.frequency(a4: a4)));
    } catch (error) {
      debugPrint('Reference note: $error');
      if (!ref.mounted) return;
      state = state.copyWith(playing: () => null, toneFailed: true);
    }
  }

  Future<void> _stopTone() async {
    _resumeAfterTone = false;
    state = state.copyWith(
      playing: () => null,
      selectedString: _autoAfterTone ? () => null : null,
    );
    _autoAfterTone = false;
    await ref.read(tonePlayerProvider).stop();
  }

  /// Silence, whatever is going on: the app is no longer visible. Returns
  /// whether the tuner was listening.
  bool suspend() {
    final listening = state.status != TunerStatus.stopped || _resumeAfterTone;
    if (state.playing != null) _stopTone().ignore();
    if (state.status != TunerStatus.stopped) stop().ignore();
    return listening;
  }

  void _onSelectionChanged() {
    _tracker = null;
    _resetSteady();
    state = state.copyWith(
      reading: () => null,
      selectedString: () => null,
      tuned: const {},
    );
    if (state.playing != null) toggleTone().ignore();
  }

  void _onA4Changed() {
    _resetSteady();
    state = state.copyWith(reading: () => null, tuned: const {});
    final playing = state.playing;
    if (playing != null) _playTone(playing).ignore();
  }

  void _onSound(Uint8List bytes) {
    final rate = ref.read(microphoneProvider).sampleRate;
    var tracker = _tracker;
    if (tracker == null || rate != _trackerRate) {
      _trackerRate = rate;
      tracker = _tracker = PitchTracker(
        detector: PitchDetector(
          sampleRate: rate,
          windowSize: windowSizeFor(_strings),
        ),
        // Same pace, about 40 readings a second, whatever the window.
        hopSize: _hopSize,
      );
      _smoother = PitchSmoother(interval: _hopSize / rate);
    }
    final pitches = tracker.add(bytes);
    if (pitches.isEmpty) return;
    var tuned = state.tuned;
    var reading = state.reading;
    var measure = state.measure;
    final smoother = _smoother!..speed = ref.read(needleSpeedProvider);
    for (final pitch in pitches) {
      final frequency = smoother.add(pitch?.frequency);
      reading = frequency == null
          ? null
          : _read(frequency, before: reading, held: smoother.holding);
      _sinceMeasure++;
      // Another note shows its figures at once.
      if (reading != null &&
          (measure == null ||
              reading.target != measure.target ||
              _sinceMeasure >= _measureReadings)) {
        measure = reading;
        _sinceMeasure = 0;
      }
      final string = _steadyStringAfter(reading);
      if (string != null && !tuned.contains(string)) {
        tuned = {...tuned, string};
      }
    }
    state = state.copyWith(
      reading: () => reading,
      measure: measure,
      tuned: tuned,
    );
  }

  Reading _read(double frequency, {Reading? before, required bool held}) {
    Reading reading(Note target, double cents, [int? string]) => Reading(
          frequency: frequency,
          target: target,
          cents: cents,
          inTune: cents.abs() <=
              (before != null && before.inTune && before.target == target
                  ? Reading.looseTolerance
                  : Reading.tolerance),
          held: held,
          string: string,
        );

    final a4 = ref.read(a4Provider).toDouble();
    final strings = _strings;
    if (strings.isEmpty) {
      final note = Note.nearest(frequency, a4: a4);
      return reading(note, note.centsFrom(frequency, a4: a4));
    }
    var best = state.selectedString ?? 0;
    if (state.selectedString == null) {
      for (var i = 1; i < strings.length; i++) {
        if (strings[i].centsFrom(frequency, a4: a4).abs() <
            strings[best].centsFrom(frequency, a4: a4).abs()) {
          best = i;
        }
      }
    }
    return reading(
      strings[best],
      strings[best].centsFrom(frequency, a4: a4),
      best,
    );
  }

  /// The string of [reading] once it stayed in tune long enough.
  int? _steadyStringAfter(Reading? reading) {
    final string = reading?.string;
    if (string == null ||
        reading!.held ||
        reading.cents.abs() > Reading.tolerance) {
      _resetSteady();
      return null;
    }
    _steady = string == _steadyString ? _steady + 1 : 1;
    _steadyString = string;
    return _steady >= _steadyReadings ? string : null;
  }

  void _resetSteady() {
    _steady = 0;
    _steadyString = null;
  }
}
