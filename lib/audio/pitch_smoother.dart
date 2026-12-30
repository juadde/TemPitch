import 'dart:math' as math;

/// How fast the needle follows the sound, from the calmest step (0) to the
/// most responsive one ([max]). Each step is quicker than the previous one by
/// the same ratio, so that all of them feel equally far apart.
class NeedleSpeed {
  const NeedleSpeed(this.step) : assert(step >= 0 && step <= max);

  final int step;

  static const max = 10;
  static const standard = NeedleSpeed(5);

  /// Time constant, in seconds, for the smallest moves.
  double get small => _between(0.9, 0.05);

  /// Time constant, in seconds, for the large moves.
  double get large => _between(0.25, 0.02);

  /// Time the needle takes to glide from one reading to the next.
  Duration get glide =>
      Duration(milliseconds: _between(150, 40).round());

  double _between(double slowest, double fastest) =>
      slowest * math.pow(fastest / slowest, step / max);

  @override
  bool operator ==(Object other) => other is NeedleSpeed && other.step == step;

  @override
  int get hashCode => step.hashCode;

  @override
  String toString() => 'NeedleSpeed($step)';
}

/// A pitch calm enough to be read, from the raw series of a `PitchTracker`.
///
/// Small wobbles are averaged out, larger moves (the peg is being turned) are
/// followed faster, and another note is shown at once. The last value stays
/// for a moment after the sound, long enough to read it.
class PitchSmoother {
  PitchSmoother({
    required double interval,
    this.speed = NeedleSpeed.standard,
  })  : _interval = interval,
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
