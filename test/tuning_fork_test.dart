import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/music/note.dart';
import 'package:tempitch/state/settings.dart';
import 'package:tempitch/state/tuning_fork.dart';

import 'fakes.dart';

void main() {
  late Fakes fakes;
  late ProviderContainer container;

  Future<void> setUpWith(Map<String, Object> prefs) async {
    fakes = await Fakes.create(prefs);
    container = ProviderContainer.test(overrides: fakes.overrides);
    container.listen(tuningForkProvider, (_, _) {});
  }

  setUp(() => setUpWith({}));

  TuningForkState state() => container.read(tuningForkProvider);
  TuningForkController fork() => container.read(tuningForkProvider.notifier);

  test('gives A4, then any note', () async {
    await fork().toggle();
    expect(fakes.player.playing, closeTo(440, 0.05));
    await fork().select(Note.parse('C5'));
    expect(fakes.player.playing, closeTo(523.25, 0.05));
    await fork().toggle();
    expect(fakes.player.wav, isNull);
    // Choosing a note does not play it.
    await fork().select(Note.parse('D5'));
    expect(fakes.player.wav, isNull);
  });

  test('every note is in tune', () async {
    await fork().toggle();
    for (var midi = TuningForkController.lowest.midi;
        midi <= TuningForkController.highest.midi;
        midi++) {
      await fork().select(Note(midi));
      expect(
        Note(midi).centsFrom(fakes.player.playing!),
        closeTo(0, 0.5),
        reason: '${Note(midi)}',
      );
    }
  });

  test('follows the pitch of A4', () async {
    await fork().toggle();
    container.read(a4Provider.notifier).set(442);
    await pumpEventQueue();
    expect(fakes.player.playing, closeTo(442, 0.05));
  });

  test('remembers the note, within its range', () async {
    await fork().select(Note.parse('E5'));
    await fork().select(Note.parse('C2'));
    expect(state().note, Note.parse('E5'));
    final again = ProviderContainer.test(overrides: fakes.overrides);
    expect(again.read(tuningForkProvider).note, Note.parse('E5'));
    await setUpWith({'fork_note': 5});
    expect(state().note, TuningForkController.lowest);
  });

  test('a failure is reported', () async {
    fakes.player.error = StateError('no output');
    await fork().toggle();
    expect(state().playing, isFalse);
    expect(state().failed, isTrue);
  });
}
