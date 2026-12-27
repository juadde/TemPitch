import 'dart:typed_data';

/// A mono 16-bit WAV file of [samples], given between -1 and 1.
Uint8List wavFile(Float64List samples, {required int sampleRate}) {
  const headerSize = 44;
  final size = samples.length * 2;
  final data = ByteData(headerSize + size);
  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      data.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + size, Endian.little);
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
  data.setUint32(40, size, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(
      headerSize + i * 2,
      (samples[i] * 32767).round(),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}
