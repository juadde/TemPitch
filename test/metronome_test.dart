import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/audio/metronome.dart';
import 'package:tempitch/state/metronome.dart';

import 'fakes.dart';
import 'signals.dart';

/// Start (sample) and height of each click.
List<(int, double)> clicksOf(Float64List samples) {
  final clicks = <(int, double)>[];
  var silence = 1 << 30;
  for (var i = 0; i < samples.length; i++) {
    final level = samples[i].abs();
    if (level < 0.001) {
      silence++;
      continue;
    }
    // Longer than a zero crossing: a new click.
    if (silence > 200) clicks.add((i, 0));
    silence = 0;
    if (level > clicks.last.$2) clicks.last = (clicks.last.$1, level);
  }
  return clicks;
}

void main() {
  group('bar', () {
    for (final beat in const [
      Beat(tempo: 120),
      Beat(tempo: 97, beats: 7),
      Beat(tempo: 30, beats: 12),
      Beat(tempo: 133, beats: 3, clicks: 3),
      Beat(tempo: 300, beats: 5, clicks: 4),
    ]) {
      test('${beat.tempo} BPM, ${beat.beats} x ${beat.clicks}: every click '
          'is on time, bar after bar', () {
        final bar = samplesOf(barWav(beat));
        final clicks =
            clicksOf(Float64List.fromList([...bar, ...bar, ...bar]));
        final interval = 60 * testRate / beat.tempo / beat.clicks;
        expect(clicks, hasLength(3 * beat.beats * beat.clicks));
        for (final (i, (start, _)) in clicks.indexed) {
          // 3 samples are 0.07 ms.
          expect(start, closeTo(i * interval, 3), reason: 'click $i');
        }
      });
    }

    test('accents', () {
      List<double> levels(Beat beat) => [
            for (final (_, level) in clicksOf(samplesOf(barWav(beat)))) level,
          ];
      final [first, off, second, _] = levels(const Beat(beats: 2, clicks: 2));
      expect(first, greaterThan(second * 1.1));
      expect(second, greaterThan(off * 1.5));
      final [a, b] = levels(const Beat(beats: 2, accent: false));
      expect(a, closeTo(b, 0.001));
    });

    test('ends in silence, so it loops without a click', () {
      final bar = samplesOf(barWav(const Beat(tempo: 300, clicks: 4)));
      expect(bar.first, 0);
      expect(bar.last.abs(), lessThan(0.001));
    });
  });

  test('limits', () {
    const beat = Beat();
    expect(beat.copyWith(tempo: 5).tempo, 30);
    expect(beat.copyWith(tempo: 500).tempo, 300);
    expect(beat.copyWith(beats: 0).beats, 1);
    expect(beat.copyWith(clicks: 9).clicks, 4);
  });

  test('beat heard at a position, counted from the start or the bar', () {
    const beat = Beat(tempo: 60, beats: 3);
    int at(int ms) => beat.beatAt(Duration(milliseconds: ms));
    expect([0, 999, 1000, 2999, 3000, 7500].map(at), [0, 0, 1, 2, 0, 1]);
  });

  test('tempo markings', () {
    expect(
      [40, 70, 90, 110, 140, 170, 190, 250].map((t) => Beat(tempo: t).marking),
      [
        'Largo', 'Adagio', 'Andante', 'Moderato', //
        'Allegro', 'Vivace', 'Presto', 'Prestissimo',
      ],
    );
  });

  group('taps', () {
    int? tapAll(TapTempo taps, List<int> times) {
      int? tempo;
      for (final ms in times) {
        tempo = taps.tap(Duration(milliseconds: ms));
      }
      return tempo;
    }

    test('one is not enough, more are averaged', () {
      final taps = TapTempo();
      expect(tapAll(taps, [0]), isNull);
      expect(tapAll(taps, [480]), 125);
      expect(tapAll(taps, [1010, 1500]), 120);
    });

    test('a pause starts again', () {
      expect(tapAll(TapTempo(), [0, 500, 1000, 5000, 6000]), 60);
      expect(tapAll(TapTempo(), [0, 500, 5000]), isNull);
    });

    test('the tempo can change on the way', () {
      final times = [for (var i = 0; i < 8; i++) i * 1000];
      for (var i = 0; i < 8; i++) {
        times.add(times.last + 500);
      }
      expect(tapAll(TapTempo(), times), 120);
    });

    test('stays within the limits', () {
      expect(tapAll(TapTempo(), [0, 10]), 300);
      expect(tapAll(TapTempo(), [0, 0]), isNull);
    });
  });

  group('controller', () {
    late Fakes fakes;
    late ProviderContainer container;

    Future<void> setUpWith(Map<String, Object> prefs) async {
      fakes = await Fakes.create(prefs);
      container = ProviderContainer.test(overrides: fakes.overrides);
      container.listen(metronomeProvider, (_, _) {});
    }

    setUp(() => setUpWith({}));

    MetronomeState state() => container.read(metronomeProvider);
    MetronomeController metronome() =>
        container.read(metronomeProvider.notifier);

    test('plays, changes and stops', () async {
      await metronome().toggle();
      expect(state().playing, isTrue);
      expect(fakes.metronomePlayer.wav, barWav(const Beat()));
      expect(metronome().currentBeat, 0);

      // As a slider does: many values, one new sound.
      for (var tempo = 101; tempo <= 120; tempo++) {
        metronome().set(state().beat.copyWith(tempo: tempo));
      }
      expect(fakes.metronomePlayer.plays, 1);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(fakes.metronomePlayer.plays, 2);
      expect(fakes.metronomePlayer.wav, barWav(const Beat(tempo: 120)));

      metronome().set(state().beat.copyWith(tempo: 130));
      await metronome().toggle();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(fakes.metronomePlayer.wav, isNull);
      expect(metronome().currentBeat, isNull);
    });

    test('remembers its settings', () async {
      const beat = Beat(tempo: 88, beats: 6, clicks: 2, accent: false);
      metronome().set(beat);
      final again = ProviderContainer.test(overrides: fakes.overrides);
      expect(again.read(metronomeProvider).beat, beat);
    });

    test('a failure is reported', () async {
      fakes.metronomePlayer.error = StateError('no output');
      await metronome().start();
      expect(state().playing, isFalse);
      expect(state().failed, isTrue);
    });
  });
}
