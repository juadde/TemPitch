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
