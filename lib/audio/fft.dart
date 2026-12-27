import 'dart:math' as math;
import 'dart:typed_data';

/// In-place radix-2 FFT of a fixed power-of-two size, with its tables
/// computed once.
class Fft {
  Fft(this.size)
      : assert(size >= 2 && size & (size - 1) == 0, 'size: a power of two'),
        _cos = Float64List(size ~/ 2),
        _sin = Float64List(size ~/ 2),
        _reversed = Uint32List(size) {
    for (var i = 0; i < size ~/ 2; i++) {
      _cos[i] = math.cos(2 * math.pi * i / size);
      _sin[i] = math.sin(2 * math.pi * i / size);
    }
    for (var i = 1; i < size; i++) {
      _reversed[i] = (_reversed[i >> 1] >> 1) | (i.isOdd ? size >> 1 : 0);
    }
  }

  final int size;
  final Float64List _cos;
  final Float64List _sin;
  final Uint32List _reversed;

  void transform(Float64List re, Float64List im) {
    for (var i = 0; i < size; i++) {
      final j = _reversed[i];
      if (j > i) {
        final r = re[i];
        re[i] = re[j];
        re[j] = r;
        final m = im[i];
        im[i] = im[j];
        im[j] = m;
      }
    }
    for (var half = 1; half < size; half <<= 1) {
      final step = size ~/ (2 * half);
      for (var start = 0; start < size; start += 2 * half) {
        for (var k = 0, t = 0; k < half; k++, t += step) {
          final a = start + k;
          final b = a + half;
          final c = _cos[t];
          final s = _sin[t];
          final r = re[b] * c + im[b] * s;
          final m = im[b] * c - re[b] * s;
          re[b] = re[a] - r;
          im[b] = im[a] - m;
          re[a] += r;
          im[a] += m;
        }
      }
    }
  }
}
