import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/tone.dart';
import '../music/note.dart';
import 'settings.dart';
import 'tuner.dart';

@immutable
class TuningForkState {
  const TuningForkState({
    required this.note,
    this.playing = false,
    this.failed = false,
  });

  final Note note;
  final bool playing;

  /// The note could not be played.
  final bool failed;
}

final tuningForkProvider =
    NotifierProvider<TuningForkController, TuningForkState>(
        TuningForkController.new);

class TuningForkController extends Notifier<TuningForkState> {
  static const _key = 'fork_note';

  /// What the speaker of a phone plays well: from C3 to B6.
  static const minOctave = 3;
  static const maxOctave = 6;
  static final lowest = Note.parse('C$minOctave');
  static final highest = Note.parse('B$maxOctave');

  @override
  TuningForkState build() {
    final player = ref.watch(tonePlayerProvider);
    ref
      ..listen(a4Provider, (_, _) {
        if (state.playing) _play();
      })
      ..onDispose(() => player.stop().ignore());
    final midi = ref.watch(sharedPreferencesProvider).getInt(_key) ?? 69;
    return TuningForkState(
      note: Note(midi.clamp(lowest.midi, highest.midi)),
    );
  }

  /// The note being played changes at once.
  Future<void> select(Note note) async {
    if (note.midi < lowest.midi || note.midi > highest.midi) return;
    state = TuningForkState(note: note, playing: state.playing);
    ref.read(sharedPreferencesProvider).setInt(_key, note.midi);
    if (state.playing) await _play();
  }

  Future<void> toggle() async {
    if (state.playing) return stop();
    state = TuningForkState(note: state.note, playing: true);
    await _play();
  }

  Future<void> stop() async {
    if (!state.playing) return;
    state = TuningForkState(note: state.note);
    await ref.read(tonePlayerProvider).stop();
  }

  Future<void> _play() async {
    final a4 = ref.read(a4Provider).toDouble();
    try {
      await ref.read(tonePlayerProvider).play(
            toneWav(state.note.frequency(a4: a4), timbre: Timbre.fork),
          );
    } catch (error) {
      debugPrint('Tuning fork: $error');
      if (!ref.mounted) return;
      state = TuningForkState(note: state.note, failed: true);
    }
  }
}
