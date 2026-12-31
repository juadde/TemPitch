import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/audio/fft.dart';
import 'package:tempitch/audio/pitch_detector.dart';
import 'package:tempitch/audio/pitch_tracker.dart';
import 'package:tempitch/music/instruments.dart';
import 'package:tempitch/state/tuner.dart';

import 'signals.dart';

void main() {
  test('FFT matches the definition of the transform', () {
    const n = 16;
    final input = noise(n);
    final re = Float64List.fromList(input);
    final im = Float64List(n);
    Fft(n).transform(re, im);
    for (var k = 0; k < n; k++) {
      var r = 0.0;
      var m = 0.0;
      for (var i = 0; i < n; i++) {
        r += input[i] * math.cos(2 * math.pi * k * i / n);
        m -= input[i] * math.sin(2 * math.pi * k * i / n);
      }
      expect(re[k], closeTo(r, 1e-9));
      expect(im[k], closeTo(m, 1e-9));
    }
  });

  group('PitchDetector', () {
    PitchDetector detector({int window = 4096, int rate = testRate}) =>
        PitchDetector(sampleRate: rate, windowSize: window);

    // Each string of each instrument, as the app listens to it: in tune and
    // a quarter tone off, with some noise.
    for (final instrument in instruments) {
      for (final tuning in instrument.tunings) {
        test('${instrument.id.name} ${tuning.id.name}: within 1 cent', () {
          final strings = tuning.strings;
          final d = detector(window: windowSizeFor(strings));
          for (final note in strings) {
            for (final shift in [-50, -7, 0, 7, 50]) {
              final f = note.frequency() * math.pow(2, shift / 1200);
              final pitch = d.detect(
                pluck(f, length: d.windowSize, noise: 0.005),
              );
              expect(pitch, isNotNull, reason: '$note $shift');
              expect(cents(pitch!.frequency, f), closeTo(0, 1),
                  reason: '$note $shift: $pitch, played $f');
            }
          }
        });
      }
    }

    test('hears the note when its fundamental is missing', () {
      final d = detector(window: 8192);
      for (final f in [30.87, 41.2, 55.0, 82.41]) {
        final pitch = d.detect(
          pluck(f, length: 8192, harmonics: [0, 0.8, 1, 0.6, 0.4, 0.3]),
        );
        expect(cents(pitch!.frequency, f), closeTo(0, 2));
      }
    });

    test('no octave error when the second harmonic dominates', () {
      final pitch = detector()
          .detect(pluck(110, harmonics: [0.35, 1, 0.3, 0.2, 0.1, 0.1]));
      expect(cents(pitch!.frequency, 110), closeTo(0, 1));
    });

    test('no octave error when the odd harmonics are faint', () {
      // The attack of a low string; the odd harmonics have 3 % of the power.
      const harmonics = [0.15, 1.0, 0.08, 0.3, 0.06, 0.2];
      for (final f in [30.87, 41.2, 82.41, 87.31, 110.0, 123.47, 196.0]) {
        final d = detector(window: f < 60 ? 8192 : 4096);
        final pitch = d.detect(pluck(
          f,
          length: d.windowSize,
          harmonics: harmonics,
          noise: 0.005,
        ));
        expect(cents(pitch!.frequency, f), closeTo(0, 2), reason: '$f');
      }
    });

    test('a high string is not taken for its octave below', () {
      // With the hum of the mains, or with a low string that still rings.
      for (final low in [
        pluck(50, harmonics: [1, 0.5, 0.3], decay: 0, level: 0.02),
        pluck(110, level: 0.02),
      ]) {
        final pitch = detector().detect(mix({0: pluck(329.63), 0.0001: low})
            .sublist(0, 4096));
        expect(cents(pitch!.frequency, 329.63), closeTo(0, 5));
      }
    });

    test('a pure sine', () {
      final pitch = detector().detect(pluck(440, harmonics: [1], decay: 0));
      expect(cents(pitch!.frequency, 440), closeTo(0, 0.2));
      expect(pitch.clarity, greaterThan(0.99));
    });

    test('a stiff string stays within 5 cents of its fundamental', () {
      final pitch = detector().detect(pluck(82.41, stiffness: 0.0001));
      expect(cents(pitch!.frequency, 82.41), closeTo(0, 5));
    });

    test('a microphone with an offset, another sample rate', () {
      final d = detector(rate: 48000);
      final pitch = d.detect(pluck(196, rate: 48000, offset: 0.2));
      expect(cents(pitch!.frequency, 196), closeTo(0, 1));
    });

    test('nothing in silence, faint sound and noise', () {
      final d = detector();
      expect(d.detect(Float64List(4096)), isNull);
      expect(d.detect(pluck(220, level: 0.001)), isNull);
      for (var seed = 1; seed <= 20; seed++) {
        expect(d.detect(noise(4096, seed: seed)), isNull);
      }
    });

    test('nothing outside the range', () {
      expect(detector().detect(pluck(2500, harmonics: [1])), isNull);
    });
  });

  group('PitchTracker', () {
    PitchTracker tracker() =>
        PitchTracker(detector: PitchDetector(sampleRate: testRate));

    test('same result whatever the size of the chunks', () {
      final bytes = pcm16(pluck(196, length: 20000));
      final whole = tracker().add(bytes).map((p) => p?.frequency).toList();
      final t = tracker();
      final pieces = <double?>[];
      // Odd sizes cut samples in two.
      for (var i = 0; i < bytes.length; i += 1001) {
        pieces.addAll(t
            .add(Uint8List.sublistView(
                bytes, i, math.min(i + 1001, bytes.length)))
            .map((p) => p?.frequency));
      }
      expect(whole, hasLength((20000 - 4096) ~/ 1024 + 1));
      expect(pieces, whole);
      expect(cents(whole.last!, 196), closeTo(0, 1));
    });

    test('follows the next string', () {
      final t = tracker();
      t.add(pcm16(pluck(110, length: 30000)));
      final next = t.add(pcm16(pluck(146.83, length: 30000)));
      expect(cents(next.last!.frequency, 146.83), closeTo(0, 1));
      // No value between the two notes or far away is ever shown.
      for (final pitch in next) {
        final f = pitch!.frequency;
        expect(
          math.min(cents(f, 110).abs(), cents(f, 146.83).abs()),
          lessThan(40),
          reason: '$f',
        );
      }
    });

    test('a short wrong value is never shown', () {
      final t = tracker()..add(pcm16(pluck(110, length: 20000)));
      final heard = [
        ...t.add(pcm16(pluck(300, length: 2500))),
        ...t.add(pcm16(pluck(110, length: 20000))),
      ];
      for (final pitch in heard) {
        expect(cents(pitch!.frequency, 110).abs(), lessThan(40));
      }
    });

    test('a fading string does not jump to its octave', () {
      final sound = fadeToOctave(196);
      // The end alone is heard as the octave.
      final end = PitchDetector(sampleRate: testRate)
          .detect(Float64List.sublistView(sound, sound.length - 4096));
      expect(cents(end!.frequency, 392), closeTo(0, 5));
      final heard = tracker().add(pcm16(sound)).nonNulls;
      expect(heard.length, greaterThan(100));
      for (final pitch in heard) {
        expect(cents(pitch.frequency, 196), closeTo(0, 5));
      }
    });

    test('ignores a string that rings in sympathy', () {
      const second = testRate;
      final heard = tracker().add(pcm16(mix({
        // G3 is muted after a second, E4 goes on faintly.
        0: pluck(196, length: second),
        0.01: pluck(329.63, length: 2 * second, level: 0.02, decay: 0.2),
      }))).nonNulls;
      expect(heard, isNotEmpty);
      for (final pitch in heard) {
        expect(cents(pitch.frequency, 196).abs(), lessThan(40));
      }
    });

    test('hears a soft string while a harmonic one still rings', () {
      // E4 is the fourth harmonic of E2, A3 the second of A2.
      for (final (low, high) in [(82.41, 329.63), (110.0, 220.0)]) {
        final heard = tracker().add(pcm16(mix({
          0: pluck(low, length: 3 * testRate, decay: 2),
          2: pluck(high, length: testRate, level: 0.05),
        })));
        expect(cents(heard.last!.frequency, high), closeTo(0, 5));
      }
    });

    test('follows a slur, without an attack', () {
      final t = tracker()
        ..add(pcm16(pluck(196, length: testRate, decay: 0)));
      for (final next in [293.66, 392.0]) {
        final heard =
            t.add(pcm16(pluck(next, length: testRate ~/ 2, decay: 0)));
        expect(cents(heard.last!.frequency, next), closeTo(0, 1));
      }
    });

    test('forgets the note once it stops', () {
      final t = tracker();
      expect(t.add(pcm16(pluck(110, length: 20000))).last, isNotNull);
      expect(t.add(Uint8List(2 * 30000)).last, isNull);
    });

    test('reset drops what was heard', () {
      final t = tracker()..add(pcm16(pluck(110, length: 20000)));
      t.reset();
      expect(t.add(pcm16(pluck(110, length: 4000))), isEmpty);
    });
  });
}
