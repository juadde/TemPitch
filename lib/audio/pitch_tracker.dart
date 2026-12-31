import 'dart:math' as math;
import 'dart:typed_data';

import 'pitch_detector.dart';

/// Turns the stream of a microphone (16-bit little-endian mono PCM, in
/// chunks of any size) into a steady series of pitches.
class PitchTracker {
  PitchTracker({required PitchDetector detector, int? hopSize})
      : _detector = detector,
        hopSize = hopSize ?? detector.windowSize ~/ 4,
        _windowHops =
            (detector.windowSize / (hopSize ?? detector.windowSize ~/ 4))
                .ceil(),
        _window = Float64List(detector.windowSize),
        _ordered = Float64List(detector.windowSize);

  final PitchDetector _detector;

  /// New samples between two analyses.
  final int hopSize;

  /// Pitches the median is taken from: one wrong value never shows.
  static const _medianLength = 5;

  /// A jump larger than this (in cents) is another note, not a drift.
  static const _newNote = 80.0;

  /// Times in a row another note must be heard before it is shown (about a
  /// tenth of a second): the attack of a string gives wrong values.
  static const _confirmations = 4;

  /// Windows without a pitch before the note is considered over.
  static const _maxMisses = 4;

  /// Growth of the level that tells a string was played. A new string that is
  /// louder than what still rings makes the level grow by 1.4 at least.
  static const _attackRise = 1.3;

  /// Part of the loudest level of the note under which it is fading: a
  /// harmonic heard alone is then what remains of the same string.
  static const _fading = 0.5;

  /// Part of the loudest level under which another note that nobody played is
  /// a string ringing in sympathy.
  static const _resonance = 0.25;

  /// Highest harmonic that can outlast the others.
  static const _maxHarmonic = 4;

  /// Windows without a note (about two seconds) before what was played is
  /// forgotten and anything can be a new note.
  static const _memory = 86;

  /// Analyses during which a sound stays in the window.
  final int _windowHops;

  final Float64List _window;
  final Float64List _ordered;
  int _position = 0;
  int _filled = 0;
  int _sinceAnalysis = 0;
  int? _pendingByte;

  final List<double> _recent = [];
  final List<double> _candidates = [];
  int _misses = 0;

  /// Last note shown, remembered for a moment after its end.
  double? _note;

  /// Levels of the last windows, to notice an attack.
  final List<double> _levels = [];

  /// Loudest level since the last attack.
  double _loudest = 0;

  /// Analyses during which the last attack can still bring a new note.
  int _attack = 0;

  void reset() {
    _position = 0;
    _filled = 0;
    _sinceAnalysis = 0;
    _pendingByte = null;
    _recent.clear();
    _candidates.clear();
    _misses = 0;
    _note = null;
    _levels.clear();
    _loudest = 0;
    _attack = 0;
  }

  /// The pitches heard once [bytes] are added: one per analysis, null when
  /// nothing is played.
  List<Pitch?> add(Uint8List bytes) {
    final results = <Pitch?>[];
    var i = 0;
    // A chunk may stop in the middle of a sample.
    final pending = _pendingByte;
    if (pending != null && bytes.isNotEmpty) {
      _addSample(pending | bytes[0] << 8, results);
      _pendingByte = null;
      i = 1;
    }
    for (; i + 1 < bytes.length; i += 2) {
      _addSample(bytes[i] | bytes[i + 1] << 8, results);
    }
    if (i < bytes.length) _pendingByte = bytes[i];
    return results;
  }

  void _addSample(int unsigned, List<Pitch?> results) {
    final value = unsigned >= 0x8000 ? unsigned - 0x10000 : unsigned;
    _window[_position] = value / 0x8000;
    _position = (_position + 1) % _window.length;
    _filled = math.min(_filled + 1, _window.length);
    _sinceAnalysis++;
    if (_filled < _window.length || _sinceAnalysis < hopSize) return;
    _sinceAnalysis = 0;
    final tail = _window.length - _position;
    _ordered.setRange(0, tail, _window, _position);
    _ordered.setRange(tail, _window.length, _window);
    final level = _level();
    _followLevel(level);
    final pitch = _smooth(_sameString(_detector.detect(_ordered), level));
    if (pitch != null) _note = pitch.frequency;
    results.add(pitch);
  }

  /// Root mean square of the window, without the offset of the microphone.
  double _level() {
    var sum = 0.0;
    var squares = 0.0;
    for (final s in _ordered) {
      sum += s;
      squares += s * s;
    }
    final mean = sum / _ordered.length;
    return math.sqrt(math.max(squares / _ordered.length - mean * mean, 0));
  }

  void _followLevel(double level) {
    if (_levels.isNotEmpty && level > _attackRise * _levels.reduce(math.min)) {
      if (_attack == 0) _loudest = 0;
      _attack = _windowHops + _confirmations;
    } else if (_attack > 0) {
      _attack--;
    }
    _loudest = math.max(_loudest, level);
    _levels.add(level);
    if (_levels.length > _windowHops + 2) _levels.removeAt(0);
  }

  /// [pitch] unless it is only what remains of the note played before.
  ///
  /// The fundamental of a string often dies before its harmonics, all the
  /// more on a phone, whose microphone hardly picks up low sounds: a fading
  /// G3 ends as a G4, and the tuner would jump to the E4 string. The other
  /// strings also ring in sympathy. A new note starts with an attack, or is
  /// about as loud as the previous one when it is slurred.
  Pitch? _sameString(Pitch? pitch, double level) {
    final note = _note;
    if (pitch == null || note == null || _attack > 0) return pitch;
    if (level < _fading * _loudest) {
      for (var harmonic = 2; harmonic <= _maxHarmonic; harmonic++) {
        final fundamental = pitch.frequency / harmonic;
        if (_distance(fundamental, note) < _newNote) {
          return Pitch(frequency: fundamental, clarity: pitch.clarity);
        }
      }
      // The other way round, the note was a harmonic: this is a correction.
      for (var harmonic = 2; harmonic <= _maxHarmonic; harmonic++) {
        if (_distance(pitch.frequency * harmonic, note) < _newNote) {
          return pitch;
        }
      }
    }
    if (level < _resonance * _loudest &&
        _distance(pitch.frequency, note) > _newNote) {
      return null;
    }
    return pitch;
  }

  Pitch? _smooth(Pitch? pitch) {
    if (pitch == null) {
      _candidates.clear();
      if (++_misses >= _maxMisses) _recent.clear();
      if (_misses >= _memory) _note = null;
      return _recent.isEmpty ? null : Pitch(frequency: _median(), clarity: 0);
    }
    _misses = 0;
    final frequency = pitch.frequency;
    if (_recent.isEmpty || _distance(frequency, _median()) > _newNote) {
      if (_candidates.isNotEmpty &&
          _distance(frequency, _candidates.last) > _newNote) {
        _candidates.clear();
      }
      _candidates.add(frequency);
      if (_candidates.length < _confirmations) {
        return _recent.isEmpty
            ? null
            : Pitch(frequency: _median(), clarity: pitch.clarity);
      }
      _recent
        ..clear()
        ..addAll(_candidates);
    } else {
      _recent.add(frequency);
    }
    _candidates.clear();
    if (_recent.length > _medianLength) _recent.removeAt(0);
    return Pitch(frequency: _median(), clarity: pitch.clarity);
  }

  double _median() {
    final sorted = [..._recent]..sort();
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[middle]
        : (sorted[middle - 1] + sorted[middle]) / 2;
  }

  static double _distance(double a, double b) =>
      (1200 * math.log(a / b) / math.ln2).abs();
}
