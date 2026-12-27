import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/loop_player.dart';
import '../audio/metronome.dart';
import 'settings.dart';

final metronomePlayerProvider =
    Provider<LoopPlayer>((ref) => SoLoudLoopPlayer());

@immutable
class MetronomeState {
  const MetronomeState({
    required this.beat,
    this.playing = false,
    this.failed = false,
  });

  final Beat beat;
  final bool playing;

  /// The sound could not be played.
  final bool failed;
}

final metronomeProvider = NotifierProvider<MetronomeController, MetronomeState>(
    MetronomeController.new);

class MetronomeController extends Notifier<MetronomeState> {
  /// Changes closer than this, as on a slider, are played once.
  static const _settle = Duration(milliseconds: 150);

  final _taps = TapTempo();
  Timer? _pending;

  /// What is heard, which follows [MetronomeState.beat] a little later.
  Beat? _heard;

  LoopPlayer get _player => ref.read(metronomePlayerProvider);

  @override
  MetronomeState build() {
    final player = ref.watch(metronomePlayerProvider);
    ref.onDispose(() {
      _pending?.cancel();
      player.stop().ignore();
    });
    final prefs = ref.watch(sharedPreferencesProvider);
    return MetronomeState(
      beat: const Beat().copyWith(
        tempo: prefs.getInt('metronome_tempo'),
        beats: prefs.getInt('metronome_beats'),
        clicks: prefs.getInt('metronome_clicks'),
        accent: prefs.getBool('metronome_accent'),
      ),
    );
  }

  Future<void> toggle() => state.playing ? stop() : start();

  Future<void> start() async {
    state = MetronomeState(beat: state.beat, playing: true);
    await _play();
  }

  Future<void> stop() async {
    _pending?.cancel();
    _heard = null;
    state = MetronomeState(beat: state.beat);
    await _player.stop();
  }

  void set(Beat beat) {
    if (beat == state.beat) return;
    state = MetronomeState(beat: beat, playing: state.playing);
    ref.read(sharedPreferencesProvider)
      ..setInt('metronome_tempo', beat.tempo)
      ..setInt('metronome_beats', beat.beats)
      ..setInt('metronome_clicks', beat.clicks)
      ..setBool('metronome_accent', beat.accent);
    if (!state.playing) return;
    _pending?.cancel();
    _pending = Timer(_settle, _play);
  }

  /// One tap of the user, [at] a time from any fixed origin.
  void tap(Duration at) {
    final tempo = _taps.tap(at);
    if (tempo != null) set(state.beat.copyWith(tempo: tempo));
  }

  Future<void> _play() async {
    final beat = state.beat;
    try {
      await _player.play(barWav(beat));
      if (ref.mounted && state.playing) _heard = beat;
    } catch (error) {
      debugPrint('Metronome: $error');
      if (!ref.mounted) return;
      _heard = null;
      state = MetronomeState(beat: state.beat, failed: true);
    }
  }

  /// The beat being heard, null when silent.
  int? get currentBeat {
    final heard = _heard;
    final position = _player.position;
    return heard == null || position == null ? null : heard.beatAt(position);
  }
}
