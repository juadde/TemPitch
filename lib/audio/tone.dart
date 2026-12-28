import 'dart:math' as math;
import 'dart:typed_data';

/// Relative strength of the harmonics of the reference tone. The upper ones
/// matter: small speakers do not play the fundamental of the low strings,
/// and the ear then rebuilds it from them.
const _harmonics = [1.0, 0.6, 0.45, 0.3, 0.2, 0.12, 0.08, 0.05];

/// About one second of a steady note, as a mono 16-bit WAV file. It holds a
/// whole number of periods, so it loops without a click.
Uint8List toneWav(double frequency, {int sampleRate = 44100}) {
  final periods = math.max(1, frequency.round());
  final length = (periods * sampleRate / frequency).round();
  // Off by less than 0.05 cent once the length is rounded.
  final step = 2 * math.pi * periods / length;
  final samples = Float64List(length);
  var peak = 0.0;
  for (var i = 0; i < length; i++) {
    var value = 0.0;
    for (var h = 0; h < _harmonics.length; h++) {
      if ((h + 1) * frequency >= sampleRate / 2) break;
      value += _harmonics[h] * math.sin(step * (h + 1) * i);
    }
    samples[i] = value;
    peak = math.max(peak, value.abs());
  }

  const headerSize = 44;
  final data = ByteData(headerSize + length * 2);
  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      data.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + length * 2, Endian.little);
  ascii(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, sampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, length * 2, Endian.little);
  for (var i = 0; i < length; i++) {
    final value = (samples[i] / peak * 0.8 * 32767).round();
    data.setInt16(headerSize + i * 2, value, Endian.little);
  }
  return data.buffer.asUint8List();
}
