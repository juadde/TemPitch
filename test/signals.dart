import 'dart:math' as math;
import 'dart:typed_data';

/// Test sounds, at 44.1 kHz unless told otherwise.
const testRate = 44100;

/// A plucked string: decaying harmonics, slightly sharp as on a real (stiff)
/// string when [stiffness] is not 0.
Float64List pluck(
  double frequency, {
  int length = 4096,
  int rate = testRate,
  double level = 0.3,
  List<double> harmonics = const [1, 0.7, 0.5, 0.3, 0.2, 0.1],
  double decay = 1.5,
  double stiffness = 0,
  double noise = 0,
  double offset = 0,
  int seed = 1,
}) {
  final random = math.Random(seed);
  final out = Float64List(length);
  for (var i = 0; i < length; i++) {
    final t = i / rate;
    var value = 0.0;
    for (var h = 1; h <= harmonics.length; h++) {
      final f = h * frequency * math.sqrt(1 + stiffness * h * h);
      value += harmonics[h - 1] *
          math.exp(-decay * h * t) *
          math.sin(2 * math.pi * f * t + h);
    }
    out[i] = level * value / harmonics.length * 2 +
        noise * (random.nextDouble() * 2 - 1) +
        offset;
  }
  return out;
}

/// A string as a phone hears it until its end: the odd harmonics die first,
/// so that only its octave is left.
Float64List fadeToOctave(double frequency, {double seconds = 3}) {
  final out = Float64List((seconds * testRate).round());
  for (var i = 0; i < out.length; i++) {
    final t = i / testRate;
    final phase = 2 * math.pi * frequency * t;
    out[i] = 0.2 * math.exp(-3 * t) * (math.sin(phase) + 0.5 * math.sin(3 * phase)) +
        0.1 * math.exp(-0.7 * t) * math.sin(2 * phase + 1);
  }
  return out;
}

/// Sounds heard together, each from the given time in seconds.
Float64List mix(Map<double, Float64List> sounds) {
  final starts = {
    for (final MapEntry(:key, :value) in sounds.entries)
      (key * testRate).round(): value,
  };
  final out = Float64List(starts.entries
      .map((e) => e.key + e.value.length)
      .reduce(math.max));
  starts.forEach((start, sound) {
    for (var i = 0; i < sound.length; i++) {
      out[start + i] += sound[i];
    }
  });
  return out;
}

Float64List noise(int length, {double level = 0.3, int seed = 1}) {
  final random = math.Random(seed);
  return Float64List.fromList(
      [for (var i = 0; i < length; i++) level * (random.nextDouble() * 2 - 1)]);
}

/// 16-bit little-endian PCM, as the microphone gives it.
Uint8List pcm16(Float64List samples) {
  final data = ByteData(samples.length * 2);
  for (var i = 0; i < samples.length; i++) {
    final value = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    data.setInt16(i * 2, value, Endian.little);
  }
  return data.buffer.asUint8List();
}

/// The sound of a 16-bit mono WAV file.
Float64List samplesOf(Uint8List wav) => Float64List.fromList(
      [for (final s in Int16List.sublistView(wav, 44)) s / 32768],
    );

double cents(double a, double b) => 1200 * math.log(a / b) / math.ln2;
