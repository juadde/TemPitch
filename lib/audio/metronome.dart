import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'wav.dart';

/// What the metronome plays, bar after bar.
@immutable
class Beat {
  const Beat({
    this.tempo = 100,
    this.beats = 4,
    this.clicks = 1,
    this.accent = true,
  });

  static const minTempo = 30;
  static const maxTempo = 300;
  static const maxBeats = 12;
  static const maxClicks = 4;

  /// Beats per minute.
  final int tempo;

  /// Beats per bar.
  final int beats;

  /// Clicks per beat: 2 for eighth notes, 3 for triplets...
  final int clicks;

  /// Whether the first beat of the bar stands out.
  final bool accent;

  Beat copyWith({int? tempo, int? beats, int? clicks, bool? accent}) => Beat(
        tempo: (tempo ?? this.tempo).clamp(minTempo, maxTempo),
        beats: (beats ?? this.beats).clamp(1, maxBeats),
        clicks: (clicks ?? this.clicks).clamp(1, maxClicks),
        accent: accent ?? this.accent,
      );

  Duration get bar =>
      Duration(microseconds: (60e6 * beats / tempo).round());

  /// Index of the beat heard [position] after the start.
  int beatAt(Duration position) {
    final inBar = position.inMicroseconds % bar.inMicroseconds;
    return math.min(inBar * beats ~/ bar.inMicroseconds, beats - 1);
  }

  /// The Italian word written on scores for this tempo.
  String get marking => switch (tempo) {
        < 60 => 'Largo',
        < 76 => 'Adagio',
        < 108 => 'Andante',
        < 120 => 'Moderato',
        < 156 => 'Allegro',
        < 176 => 'Vivace',
        < 200 => 'Presto',
        _ => 'Prestissimo',
      };

  @override
  bool operator ==(Object other) =>
      other is Beat &&
      other.tempo == tempo &&
      other.beats == beats &&
      other.clicks == clicks &&
      other.accent == accent;

  @override
  int get hashCode => Object.hash(tempo, beats, clicks, accent);
}

/// One bar as a WAV file, to play in a loop. The clicks are placed in the
/// sound itself, so no timer can make them late: the bar is exact to one
/// sample (0.02 ms).
Uint8List barWav(Beat beat, {int sampleRate = 44100}) {
  final perBeat = 60 * sampleRate / beat.tempo;
  final samples = Float64List((perBeat * beat.beats).round());
  for (var i = 0; i < beat.beats * beat.clicks; i++) {
    final onBeat = i % beat.clicks == 0;
    final (frequency, level) = switch (i) {
      0 when beat.accent => (1760.0, 0.9),
      _ when onBeat => (1175.0, 0.7),
      _ => (880.0, 0.35),
    };
    _addClick(
      samples,
      (i * perBeat / beat.clicks).round(),
      frequency,
      level,
      sampleRate,
    );
  }
  return wavFile(samples, sampleRate: sampleRate);
}

/// A short, dry knock. It ends well before the next one, even at 300 beats
/// per minute with 4 clicks each (50 ms apart).
void _addClick(
  Float64List samples,
  int start,
  double frequency,
  double level,
  int sampleRate,
) {
  final length = math.min(sampleRate * 40 ~/ 1000, samples.length - start);
  for (var i = 0; i < length; i++) {
    final t = i / sampleRate;
    // Fades to nothing at the very end, to avoid a click after the click.
    final envelope = math.exp(-t * 110) * (1 - i / length);
    samples[start + i] =
        level * envelope * math.sin(2 * math.pi * frequency * t);
  }
}

/// Finds the tempo from taps.
class TapTempo {
  /// A longer pause starts a new count: just under the slowest tempo.
  static const _pause = Duration(milliseconds: 2100);
  static const _maxTaps = 8;

  final List<Duration> _taps = [];

  /// [at]: time of the tap, from any fixed origin. Null until the second.
  int? tap(Duration at) {
    if (_taps.isNotEmpty && at - _taps.last > _pause) _taps.clear();
    _taps.add(at);
    if (_taps.length > _maxTaps) _taps.removeAt(0);
    if (_taps.length < 2) return null;
    final span = (_taps.last - _taps.first).inMicroseconds;
    if (span <= 0) return null;
    return (60e6 * (_taps.length - 1) / span)
        .round()
        .clamp(Beat.minTempo, Beat.maxTempo);
  }
}
