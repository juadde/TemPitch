import 'dart:math' as math;
import 'dart:typed_data';

import 'fft.dart';

/// A pitch found in a window of sound.
class Pitch {
  const Pitch({required this.frequency, required this.clarity});

  /// Fundamental frequency, in Hz.
  final double frequency;

  /// How periodic the sound is: 1 for a perfectly periodic one, close to 0
  /// for noise.
  final double clarity;

  @override
  String toString() => 'Pitch(${frequency.toStringAsFixed(2)} Hz, $clarity)';
}

/// Finds the fundamental frequency of a monophonic sound with the McLeod
/// pitch method (P. McLeod, G. Wyvill, "A smarter way to find pitch", 2005).
///
/// It looks for the period of the wave rather than for the loudest
/// frequency, so it hears the right note even when the microphone hardly
/// picks up the fundamental (low strings on a phone).
class PitchDetector {
  PitchDetector({
    required this.sampleRate,
    this.windowSize = 4096,
    this.minFrequency = 25,
    this.maxFrequency = 1800,
    this.minLevel = 0.0015,
    this.minClarity = 0.8,
  })  : _fft = Fft(windowSize * 2),
        _re = Float64List(windowSize * 2),
        _im = Float64List(windowSize * 2),
        _nsdf = Float64List(windowSize),
        _hann = Float64List.fromList([
          for (var i = 0; i < windowSize; i++)
            0.5 - 0.5 * math.cos(2 * math.pi * i / windowSize),
        ]);

  final int sampleRate;

  /// Samples analysed at once: at least two periods of the lowest note.
  final int windowSize;
  final double minFrequency;
  final double maxFrequency;

  /// Root mean square level (full scale is 1) below which it is silence.
  final double minLevel;

  /// Clarity below which the sound has no definite pitch.
  final double minClarity;

  /// A peak this close to the highest one is taken as the period: the first
  /// such peak, since the multiples of the period give peaks as high.
  static const _peakThreshold = 0.9;

  /// How much better the wave must repeat itself after twice the period for
  /// the octave below to be considered.
  static const _octaveGain = 0.01;

  /// Power of a harmonic compared with the strongest one (-30 dB), and with
  /// the sound around it (10 dB), for it to be more than noise.
  static const _harmonicFloor = 0.001;
  static const _harmonicContrast = 10.0;

  final Fft _fft;
  final Float64List _re;
  final Float64List _im;
  final Float64List _nsdf;
  final Float64List _hann;

  /// The pitch of [samples] ([windowSize] values between -1 and 1), or null
  /// for silence and for sounds without a clear pitch.
  Pitch? detect(Float64List samples) {
    assert(samples.length == windowSize);
    var mean = 0.0;
    for (final s in samples) {
      mean += s;
    }
    mean /= windowSize;
    var energy = 0.0;
    for (var i = 0; i < windowSize; i++) {
      // Cheap microphones add a constant offset, which would hide the peaks.
      final s = samples[i] - mean;
      _re[i] = s;
      energy += s * s;
    }
    if (math.sqrt(energy / windowSize) < minLevel) return null;

    final maxLag = math.min(
      (sampleRate / minFrequency).ceil() + 1,
      windowSize * 3 ~/ 4,
    );
    _computeNsdf(energy, samples, mean, maxLag);
    final lag = _period(maxLag);
    if (lag == null) return null;
    final peak = _refine(_octaveBelow(lag, maxLag, samples, mean), maxLag);
    if (peak.height < minClarity) return null;
    final frequency = sampleRate / peak.lag;
    if (frequency < minFrequency || frequency > maxFrequency) return null;
    return Pitch(
      frequency: frequency,
      clarity: math.min(peak.height, 1),
    );
  }

  /// Normalized square difference function, 1 where the wave repeats itself.
  /// The autocorrelation it needs is the inverse transform of the power
  /// spectrum; zero padding keeps the ends from wrapping around.
  void _computeNsdf(
      double energy, Float64List samples, double mean, int maxLag) {
    _re.fillRange(windowSize, windowSize * 2, 0);
    _im.fillRange(0, windowSize * 2, 0);
    _fft.transform(_re, _im);
    for (var i = 0; i < windowSize * 2; i++) {
      _re[i] = _re[i] * _re[i] + _im[i] * _im[i];
      _im[i] = 0;
    }
    // The power spectrum is even: the forward transform is also the inverse
    // one, up to the scale.
    _fft.transform(_re, _im);
    final scale = 1 / (windowSize * 2);
    var squares = 2 * energy;
    for (var lag = 0; lag < maxLag; lag++) {
      _nsdf[lag] = squares > 1e-12 ? 2 * _re[lag] * scale / squares : 0;
      final first = samples[lag] - mean;
      final last = samples[windowSize - 1 - lag] - mean;
      squares -= first * first + last * last;
    }
  }

  /// The highest point of each positive lobe after the one of lag 0, then
  /// the first of them that is close enough to the highest.
  int? _period(int maxLag) {
    var lag = 1;
    while (lag < maxLag && _nsdf[lag] > 0) {
      lag++;
    }
    final peaks = <int>[];
    var highest = 0.0;
    while (lag < maxLag) {
      while (lag < maxLag && _nsdf[lag] <= 0) {
        lag++;
      }
      var best = -1;
      while (lag < maxLag && _nsdf[lag] > 0) {
        if (best < 0 || _nsdf[lag] > _nsdf[best]) best = lag;
        lag++;
      }
      // A lobe cut by the end of the range has no known top.
      if (best >= 2 && best < maxLag - 1) {
        peaks.add(best);
        highest = math.max(highest, _nsdf[best]);
      }
    }
    for (final peak in peaks) {
      if (_nsdf[peak] >= _peakThreshold * highest) return peak;
    }
    return null;
  }

  /// [lag], or twice as much when the note is an octave lower.
  ///
  /// A low string often starts with its even harmonics much louder than the
  /// odd ones, and then nearly repeats itself after half its period. The odd
  /// harmonics are still there: at least two of them must stand out, which
  /// neither noise nor the hum of the mains gives. The twelfth below is not
  /// looked for: a low string that rings (A2) would hide a high one (E4).
  int _octaveBelow(int lag, int maxLag, Float64List samples, double mean) {
    final spread = 2 + lag ~/ 50;
    final first = lag * 2 - spread;
    final last = lag * 2 + spread;
    if (last + 1 >= maxLag) return lag;
    var best = first;
    for (var i = first; i <= last; i++) {
      if (_nsdf[i] > _nsdf[best]) best = i;
    }
    if (best == first || best == last) return lag;
    if (_nsdf[best] < _nsdf[lag] + _octaveGain) return lag;

    final frequency = sampleRate / best;
    double power(double harmonic) =>
        _power(samples, mean, harmonic * frequency);
    final strongest = [2.0, 4.0, 6.0, 8.0].map(power).reduce(math.max);
    var found = 0;
    for (final harmonic in [1.0, 3.0, 5.0, 7.0]) {
      final height = power(harmonic);
      if (height > _harmonicFloor * strongest &&
          height > _harmonicContrast * power(harmonic - 0.5) &&
          height > _harmonicContrast * power(harmonic + 0.5)) {
        found++;
      }
    }
    return found >= 2 ? best : lag;
  }

  /// Power of [samples] at one frequency (Goertzel algorithm). The Hann
  /// window keeps the strong harmonics from covering their neighbours.
  double _power(Float64List samples, double mean, double frequency) {
    final factor = 2 * math.cos(2 * math.pi * frequency / sampleRate);
    var last = 0.0;
    var previous = 0.0;
    for (var i = 0; i < windowSize; i++) {
      final value = (samples[i] - mean) * _hann[i] + factor * last - previous;
      previous = last;
      last = value;
    }
    return last * last + previous * previous - factor * last * previous;
  }

  /// Between two samples: the top of the parabola through the peak and its
  /// neighbours. A high note lasts few samples per period, so its period is
  /// then measured over several of them, which divides the error as much.
  ({double lag, double height}) _refine(int lag, int maxLag) {
    var result = _parabola(lag);
    final height = result.height;
    // Past half the window, too little sound is left to compare.
    final limit = math.min(maxLag - 2, windowSize ~/ 2);
    for (var count = 2; count <= 8; count *= 2) {
      final expected = (result.lag * count).round();
      if (expected + 2 >= limit) break;
      var best = expected;
      for (var i = expected - 2; i <= expected + 2; i++) {
        if (_nsdf[i] > _nsdf[best]) best = i;
      }
      // The top must be a real one, about as high as the first.
      if (_nsdf[best] < 0.9 * height ||
          _nsdf[best] < _nsdf[best - 1] ||
          _nsdf[best] < _nsdf[best + 1]) {
        break;
      }
      result = (lag: _parabola(best).lag / count, height: height);
    }
    return result;
  }

  ({double lag, double height}) _parabola(int lag) {
    final before = _nsdf[lag - 1];
    final top = _nsdf[lag];
    final after = _nsdf[lag + 1];
    final curve = before - 2 * top + after;
    if (curve >= 0) return (lag: lag.toDouble(), height: top);
    final shift = 0.5 * (before - after) / curve;
    return (
      lag: lag + shift,
      height: top - 0.25 * (before - after) * shift,
    );
  }
}
