import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/audio/pitch_detector.dart';
import 'package:tempitch/audio/tone.dart';

import 'signals.dart';

void main() {
  test('a valid WAV file', () {
    final wav = toneWav(440);
    final data = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav, 0, 4), 'RIFF');
    expect(String.fromCharCodes(wav, 8, 16), 'WAVEfmt ');
    expect(data.getUint32(4, Endian.little), wav.length - 8);
    expect(data.getUint32(24, Endian.little), 44100);
    expect(data.getUint32(40, Endian.little), wav.length - 44);
  });

  test('the tuning fork is nearly pure', () {
    double fifthHarmonic(Timbre timbre) {
      final samples = samplesOf(toneWav(440, timbre: timbre));
      var re = 0.0;
      var im = 0.0;
      for (var i = 0; i < samples.length; i++) {
        re += samples[i] * math.cos(2 * math.pi * 2200 * i / testRate);
        im += samples[i] * math.sin(2 * math.pi * 2200 * i / testRate);
      }
      return math.sqrt(re * re + im * im) / samples.length;
    }

    expect(fifthHarmonic(Timbre.fork), lessThan(0.0001));
    expect(fifthHarmonic(Timbre.string), greaterThan(0.01));
  });

  test('a strum holds each note, fades out and stays in range', () {
    const chord = [82.407, 123.471, 164.814, 207.652, 246.942, 329.628];
    final samples = samplesOf(strumWav(chord));
    double strength(double frequency) {
      var re = 0.0;
      var im = 0.0;
      for (var i = 0; i < testRate; i++) {
        final angle = 2 * math.pi * frequency * i / testRate;
        re += samples[testRate ~/ 4 + i] * math.cos(angle);
        im += samples[testRate ~/ 4 + i] * math.sin(angle);
      }
      return math.sqrt(re * re + im * im) / testRate;
    }

    for (final frequency in chord) {
      expect(strength(frequency), greaterThan(0.01), reason: '$frequency Hz');
    }
    expect(strength(110), lessThan(0.001));
    double loudest(int from, int to) =>
        samples.sublist(from, to).map((s) => s.abs()).reduce(math.max);
    final end = samples.length;
    expect(loudest(0, end), closeTo(0.8, 0.01));
    // No click at either end.
    expect(samples.first.abs(), lessThan(0.001));
    expect(loudest(end - 50, end), lessThan(0.001));
  });

  for (final frequency in [30.868, 82.407, 196.0, 440.0, 659.255]) {
    test('$frequency Hz: in tune, and loops without a click', () {
      final wav = toneWav(frequency);
      final samples = Int16List.sublistView(wav, 44);
      // Played twice in a row, as in a loop: the join is in the window.
      const window = 8192;
      final joined = Float64List.fromList([
        for (var i = 0; i < window; i++)
          samples[(samples.length - window ~/ 2 + i) % samples.length] / 32768,
      ]);
      final pitch =
          PitchDetector(sampleRate: 44100, windowSize: window).detect(joined)!;
      expect(cents(pitch.frequency, frequency), closeTo(0, 0.5));
      expect(pitch.clarity, greaterThan(0.99));

      var largest = 0.0;
      for (var i = 1; i < samples.length; i++) {
        final step = (samples[i] - samples[i - 1]).abs().toDouble();
        if (step > largest) largest = step;
      }
      final join = (samples.first - samples.last).abs();
      expect(join, lessThanOrEqualTo(largest * 1.05));
    });
  }
}
