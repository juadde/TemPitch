import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/tone.dart';
import '../music/chords.dart';
import '../music/instruments.dart';
import 'settings.dart';
import 'tuner.dart';

/// Whose chords to show: the instrument of the tuner when chords are played
/// on it, else the guitar.
final chordInstrumentProvider =
    Provider<({Instrument instrument, Tuning tuning})>((ref) {
  final (:instrument, :tuning) = ref.watch(selectionProvider);
  if (tuning != null && chordInstruments.contains(instrument)) {
    return (instrument: instrument, tuning: tuning);
  }
  final guitar = chordInstruments.first;
  return (instrument: guitar, tuning: guitar.tunings.first);
});

/// The ways to play a chord on the current instrument, the most usual first.
final voicingsProvider = Provider.family<List<Voicing>, Chord>((ref, chord) {
  final (:instrument, :tuning) = ref.watch(chordInstrumentProvider);
  return voicingsFor(instrument, tuning, chord);
});

@immutable
class ChordsState {
  const ChordsState({
    required this.chord,
    this.position = 0,
    this.failed = false,
  });

  final Chord chord;

  /// Index in the ways to play [chord].
  final int position;

  /// The chord could not be played.
  final bool failed;
}

final chordsProvider =
    NotifierProvider<ChordsController, ChordsState>(ChordsController.new);

class ChordsController extends Notifier<ChordsState> {
  static const _key = 'chord';
  static const _first = Chord(0, ChordType.major);

  @override
  ChordsState build() {
    final player = ref.watch(tonePlayerProvider);
    // Another instrument has other positions.
    ref
      ..watch(chordInstrumentProvider)
      ..onDispose(() => player.stop().ignore());
    final id = ref.watch(sharedPreferencesProvider).getString(_key);
    return ChordsState(chord: Chord.parse(id ?? '') ?? _first);
  }

  void select(Chord chord) {
    if (chord == state.chord) return;
    state = ChordsState(chord: chord);
    ref.read(sharedPreferencesProvider).setString(_key, chord.id);
  }

  /// Goes [by] positions further, round to the first after the last.
  void move(int by) {
    final count = ref.read(voicingsProvider(state.chord)).length;
    if (count == 0) return;
    state = ChordsState(
      chord: state.chord,
      position: (state.position + by) % count,
    );
  }

  Future<void> play() async {
    final ChordsState(:chord, :position) = state;
    final voicing = ref.read(voicingsProvider(chord))[position];
    final tuning = ref.read(chordInstrumentProvider).tuning;
    final a4 = ref.read(a4Provider).toDouble();
    state = ChordsState(chord: chord, position: position);
    try {
      await ref.read(tonePlayerProvider).play(
            strumWav([
              for (final note in voicing.notes(tuning)) note.frequency(a4: a4),
            ]),
            loop: false,
          );
    } catch (error) {
      debugPrint('Chord: $error');
      if (!ref.mounted) return;
      state = ChordsState(
        chord: state.chord,
        position: state.position,
        failed: true,
      );
    }
  }

  Future<void> stop() => ref.read(tonePlayerProvider).stop();
}

/// The chords kept by the user, in the order they were added. They are the
/// same on every instrument, which shows them its own way.
final favoriteChordsProvider =
    NotifierProvider<FavoriteChordsController, List<Chord>>(
        FavoriteChordsController.new);

class FavoriteChordsController extends Notifier<List<Chord>> {
  static const _key = 'favorite_chords';

  @override
  List<Chord> build() => [
        ...{
          for (final id
              in ref.watch(sharedPreferencesProvider).getStringList(_key) ??
                  const <String>[])
            ?Chord.parse(id),
        },
      ];

  void toggle(Chord chord) {
    state = state.contains(chord)
        ? [for (final other in state) if (other != chord) other]
        : [...state, chord];
    ref
        .read(sharedPreferencesProvider)
        .setStringList(_key, [for (final chord in state) chord.id]);
  }
}
