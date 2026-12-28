import 'dart:math' as math;
import 'dart:typed_data';

import 'wav.dart';

/// Relative strength of the harmonics of a note.
enum Timbre {
  /// Rich, to compare with a string. The upper harmonics matter: small
  /// speakers do not play the fundamental of the low strings, and the ear
  /// then rebuilds it from them.
  string([1.0, 0.6, 0.45, 0.3, 0.2, 0.12, 0.08, 0.05]),

  /// Nearly pure, as a tuning fork.
  fork([1.0, 0.04]);

  const Timbre(this.harmonics);

  final List<double> harmonics;
}

/// About one second of a steady note, as a WAV file. It holds a whole number
/// of periods, so it loops without a click.
Uint8List toneWav(
  double frequency, {
  Timbre timbre = Timbre.string,
  int sampleRate = 44100,
}) {
  final periods = math.max(1, frequency.round());
  final length = (periods * sampleRate / frequency).round();
  // Off by less than 0.05 cent once the length is rounded.
  final step = 2 * math.pi * periods / length;
  final samples = Float64List(length);
  final harmonics = timbre.harmonics;
  var peak = 0.0;
  for (var i = 0; i < length; i++) {
    var value = 0.0;
    for (var h = 0; h < harmonics.length; h++) {
      if ((h + 1) * frequency >= sampleRate / 2) break;
      value += harmonics[h] * math.sin(step * (h + 1) * i);
    }
    samples[i] = value;
    peak = math.max(peak, value.abs());
  }
  for (var i = 0; i < length; i++) {
    samples[i] *= 0.8 / peak;
  }
  return wavFile(samples, sampleRate: sampleRate);
}

/// A strummed chord, as a WAV file: the strings start one after the other,
/// then die away.
Uint8List strumWav(List<double> frequencies, {int sampleRate = 44100}) {
  const seconds = 2.5;
  const between = 0.035;
  final samples = Float64List((seconds * sampleRate).round());
  final attack = sampleRate ~/ 500;
  for (final (string, frequency) in frequencies.indexed) {
    final start = (string * between * sampleRate).round();
    for (final (h, strength) in Timbre.string.harmonics.indexed) {
      final pitch = (h + 1) * frequency;
      if (pitch >= sampleRate / 2) break;
      // A decaying sine, each sample from the one before: many times faster
      // than sin() and exp(), which a phone would make the player wait for.
      // The high harmonics fade first, as on a string.
      final decay = math.exp(-(1.2 + 0.7 * h) / sampleRate);
      final angle = 2 * math.pi * pitch / sampleRate;
      final cos = decay * math.cos(angle);
      final sin = decay * math.sin(angle);
      var re = strength;
      var im = 0.0;
      for (var i = start; i < samples.length; i++) {
        final rise = i - start < attack ? (i - start) / attack : 1.0;
        samples[i] += im * rise;
        final next = re * cos - im * sin;
        im = re * sin + im * cos;
        re = next;
      }
    }
  }
  var peak = 0.0;
  for (final sample in samples) {
    peak = math.max(peak, sample.abs());
  }
  if (peak == 0) return wavFile(samples, sampleRate: sampleRate);
  final release = sampleRate ~/ 5;
  for (var i = 0; i < samples.length; i++) {
    // Silent at the end, not cut.
    final fall = math.min(1.0, (samples.length - 1 - i) / release);
    samples[i] *= 0.8 / peak * fall;
  }
  return wavFile(samples, sampleRate: sampleRate);
}
