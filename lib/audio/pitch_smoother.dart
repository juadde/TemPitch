import 'dart:math' as math;

/// How fast the needle follows the sound: time constants, in seconds, for the
/// smallest moves and for the large ones. The slower, the calmer.
enum NeedleSpeed {
  slow(small: 0.9, large: 0.25),
  normal(small: 0.4, large: 0.12),
  fast(small: 0.1, large: 0.04);

  const NeedleSpeed({required this.small, required this.large});

  final double small;
  final double large;
}

/// A pitch calm enough to be read, from the raw series of a `PitchTracker`.
///
/// Small wobbles are averaged out, larger moves (the peg is being turned) are
/// followed faster, and another note is shown at once. The last value stays
/// for a moment after the sound, long enough to read it.
class PitchSmoother {
  PitchSmoother({
    required double interval,
    this.speed = NeedleSpeed.normal,
  })
      : _interval = interval,
        _holdLength = (holdSeconds / interval).round();

  /// Can change while the sound is heard.
  NeedleSpeed speed;

  /// Seconds between two pitches.
  final double _interval;
  final int _holdLength;

  /// Seconds the last value stays once the sound is over.
  static const holdSeconds = 2.0;

  /// Moves of this many cents and more are large.
  static const _largeMove = 25.0;

  /// A jump larger than this (in cents) is another note.
  static const _newNote = 80.0;

  double? _frequency;
  int _held = 0;

  /// The sound is over, [add] gives its last value.
  bool get holding => _held > 0;

  /// The value to show once [frequency] is heard, or null when there is no
  /// sound to show.
  double? add(double? frequency) {
    if (frequency == null) {
      if (_frequency != null && ++_held > _holdLength) {
        _frequency = null;
        _held = 0;
      }
      return _frequency;
    }
    final shown = _frequency;
    _held = 0;
    if (shown == null) return _frequency = frequency;
    final move = 1200 * math.log(frequency / shown) / math.ln2;
    if (move.abs() > _newNote) return _frequency = frequency;
    final time = speed.small +
        (speed.large - speed.small) * math.min(move.abs() / _largeMove, 1);
    final step = move * (1 - math.exp(-_interval / time));
    return _frequency = shown * math.pow(2, step / 1200);
  }
}
