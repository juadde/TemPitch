import 'dart:math' as math;
import 'dart:typed_data';

import 'pitch_detector.dart';

/// Turns the stream of a microphone (16-bit little-endian mono PCM, in
/// chunks of any size) into a steady series of pitches.
class PitchTracker {
  PitchTracker({required PitchDetector detector, int? hopSize})
      : _detector = detector,
        hopSize = hopSize ?? detector.windowSize ~/ 4,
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

  final Float64List _window;
  final Float64List _ordered;
  int _position = 0;
  int _filled = 0;
  int _sinceAnalysis = 0;
  int? _pendingByte;

  final List<double> _recent = [];
  final List<double> _candidates = [];
  int _misses = 0;

  void reset() {
    _position = 0;
    _filled = 0;
    _sinceAnalysis = 0;
    _pendingByte = null;
    _recent.clear();
    _candidates.clear();
    _misses = 0;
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
    results.add(_smooth(_detector.detect(_ordered)));
  }

  Pitch? _smooth(Pitch? pitch) {
    if (pitch == null) {
      _candidates.clear();
      if (++_misses >= _maxMisses) _recent.clear();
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
