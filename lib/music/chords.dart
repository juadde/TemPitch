import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'instruments.dart';
import 'note.dart';

/// Kinds of chords: how each is written after its root, and its notes in
/// semitones above the root. The symbols are the same in every language.
enum ChordType {
  major('', [0, 4, 7]),
  minor('m', [0, 3, 7]),
  seventh('7', [0, 4, 7, 10]),
  minorSeventh('m7', [0, 3, 7, 10]),
  majorSeventh('maj7', [0, 4, 7, 11]),
  suspendedSecond('sus2', [0, 2, 7]),
  suspendedFourth('sus4', [0, 5, 7]),
  seventhSuspendedFourth('7sus4', [0, 5, 7, 10]),
  power('5', [0, 7]),
  sixth('6', [0, 4, 7, 9]),
  minorSixth('m6', [0, 3, 7, 9]),
  addedNinth('add9', [0, 4, 7, 2]),
  ninth('9', [0, 4, 7, 10, 2]),
  minorNinth('m9', [0, 3, 7, 10, 2]),
  majorNinth('maj9', [0, 4, 7, 11, 2]),
  diminished('dim', [0, 3, 6]),
  diminishedSeventh('dim7', [0, 3, 6, 9]),
  halfDiminished('m7♭5', [0, 3, 6, 10]),
  augmented('aug', [0, 4, 8]),
  minorMajorSeventh('m(maj7)', [0, 3, 7, 11]);

  const ChordType(this.symbol, this.intervals);

  final String symbol;
  final List<int> intervals;
}

@immutable
class Chord {
  const Chord(this.root, this.type) : assert(root >= 0 && root < 12);

  /// Reads an [id]; null when it is not one.
  static Chord? parse(String id) {
    final [root, ...rest] = id.split(':');
    final semitone = int.tryParse(root);
    final type = ChordType.values
        .where((t) => rest.length == 1 && t.name == rest.single)
        .firstOrNull;
    if (semitone == null || semitone < 0 || semitone > 11 || type == null) {
      return null;
    }
    return Chord(semitone, type);
  }

  /// Semitones above C.
  final int root;
  final ChordType type;

  /// To save it. Never changes: favorites depend on it.
  String get id => '$root:${type.name}';

  /// Its notes from the root up, in semitones above C.
  List<int> get pitchClasses =>
      [for (final interval in type.intervals) (root + interval) % 12];

  /// Steps of the scale of C and accidentals of the usual roots: E♭, A♭ and
  /// B♭ rather than D♯, G♯ and A♯.
  static const _roots = [
    (0, 0), (0, 1), (1, 0), (2, -1), (2, 0), (3, 0), //
    (3, 1), (4, 0), (5, -1), (5, 0), (6, -1), (6, 0),
  ];

  /// Semitones above C of each step of its scale.
  static const _scale = [0, 2, 4, 5, 7, 9, 11];

  /// Its notes as they are written: the third of C minor is E♭, not D♯.
  List<String> noteNames(NoteNaming naming, {required String solfege}) => [
        for (final interval in type.intervals)
          _noteName(interval, naming, solfege),
      ];

  String _noteName(int interval, NoteNaming naming, String solfege) {
    // Steps above the root: a third is two steps up, whatever its size.
    final up = switch (interval) {
      0 => 0,
      2 => 1,
      3 || 4 => 2,
      5 => 3,
      6 || 7 || 8 => 4,
      9 => 5,
      _ => 6,
    };
    final step = (_roots[root].$1 + up) % 7;
    final semitone = (root + interval) % 12;
    final accidental = (semitone - _scale[step] + 6) % 12 - 6;
    return accidental.abs() > 1
        // Simpler than a double sharp.
        ? Note(semitone).name(naming, solfege: solfege)
        : Note.spell(step, accidental, naming, solfege: solfege);
  }

  @override
  bool operator ==(Object other) =>
      other is Chord && other.root == root && other.type == type;

  @override
  int get hashCode => Object.hash(root, type);

  @override
  String toString() => id;
}

/// A way to play a chord: where to press each string.
@immutable
class Voicing {
  Voicing(this.frets) {
    _assignFingers();
  }

  /// One per string, in the order of the tuning: 0 is the open string, null
  /// a string that is not played.
  final List<int?> frets;

  /// Finger on each string: 1 (index) to 4 (little finger), null for none.
  late final List<int?> fingers;

  /// First and last strings held down together by the index, or null.
  late final (int, int)? barre;

  /// A hand has enough fingers for it.
  late final bool playable;

  Iterable<int> get _pressed => frets.nonNulls.where((f) => f > 0);

  /// Lowest and highest frets pressed; 0 when all the strings are open.
  late final int lowest = _pressed.isEmpty ? 0 : _pressed.reduce(math.min);
  late final int highest = _pressed.isEmpty ? 0 : _pressed.reduce(math.max);

  /// The notes heard, in the order of the strings.
  List<Note> notes(Tuning tuning) {
    final strings = tuning.strings;
    return [
      for (final (i, fret) in frets.indexed)
        if (fret != null) Note(strings[i].midi + fret),
    ];
  }

  void _assignFingers() {
    final pressed = [
      for (final (i, fret) in frets.indexed)
        if (fret != null && fret > 0) i,
    ];
    final atLowest = [for (final i in pressed) if (frets[i] == lowest) i];
    (int, int)? span;
    if (atLowest.length > 1) {
      final (first, last) = (atLowest.first, atLowest.last);
      // An open or silent string under the index would be pressed too.
      final possible = frets.sublist(first, last + 1).every((f) => (f ?? 0) > 0);
      // Up to four strings can have a finger each, which is easier next to
      // open strings.
      final useful = pressed.length > 4 ||
          !frets.contains(0) &&
              (highest > lowest || atLowest.length > 3);
      if (possible && useful) span = (first, last);
    }
    barre = span;

    final result = List<int?>.filled(frets.length, null);
    final others = [...pressed];
    if (span != null) {
      for (final i in atLowest) {
        result[i] = 1;
      }
      others.removeWhere(atLowest.contains);
    }
    others.sort((a, b) => frets[a] != frets[b] ? frets[a]! - frets[b]! : a - b);
    playable = others.length + (span == null ? 0 : 1) <= 4;
    if (playable) {
      var finger = span == null ? 0 : 1;
      for (final (done, i) in others.indexed) {
        // One finger per fret where the shape allows it.
        final natural = frets[i]! - lowest + 1;
        final left = others.length - done - 1;
        finger = math.min(math.max(finger + 1, natural), 4 - left);
        result[i] = finger;
      }
    }
    fingers = result;
  }

  @override
  bool operator ==(Object other) =>
      other is Voicing && listEquals(other.frets, frets);

  @override
  int get hashCode => Object.hashAll(frets);

  /// As guitarists write it: x32010, or x-10-12-12-12-10 past the ninth fret.
  @override
  String toString() =>
      frets.map((f) => f ?? 'x').join(highest > 9 ? '-' : '');
}

/// Instruments on which chords are played with frets.
final chordInstruments = [
  for (final instrument in instruments)
    if (const {
      InstrumentId.guitar,
      InstrumentId.guitar7,
      InstrumentId.ukulele,
      InstrumentId.baritoneUkulele,
      InstrumentId.mandolin,
      InstrumentId.banjo,
    }.contains(instrument.id))
      instrument,
];

final _cache = <(InstrumentId, TuningId, Chord), List<Voicing>>{};

/// The best ways to play [chord], the most usual first. They are computed
/// from the notes of the strings, so every tuning has its own.
List<Voicing> voicingsFor(
  Instrument instrument,
  Tuning tuning,
  Chord chord,
) =>
    _cache[(instrument.id, tuning.id, chord)] ??=
        _VoicingSearch(instrument, tuning, chord).run();

class _VoicingSearch {
  _VoicingSearch(Instrument instrument, Tuning tuning, this.chord)
      : open = [for (final note in tuning.strings) note.midi],
        firstString = instrument.id == InstrumentId.banjo ? 1 : 0;

  static const _count = 6;
  static const _highestFret = 13;

  /// Frets a hand covers, less one.
  var _reach = 3;

  final Chord chord;
  final List<int> open;

  /// 1 for the banjo: its first string is a short drone, open or silent.
  final int firstString;

  final _found = <(double, Voicing)>[];
  late final _tones = chord.pitchClasses;

  int get _strings => open.length - firstString;

  /// All the strings of small instruments ring. On a guitar the low ones may
  /// stay silent, and the high ones too for power chords.
  late final _fewest = chord.type == ChordType.power
      ? math.min(3, _strings - 2)
      : math.min(4, _strings);

  List<Voicing> run() {
    // A few chords of unusual tunings need a wider hand.
    for (; _found.isEmpty && _reach < 6; _reach++) {
      _extend(List.filled(open.length, null), firstString, 0, 99, 0);
    }
    _found.sort((a, b) => a.$1.compareTo(b.$1));
    final best = <Voicing>[];
    for (final (_, voicing) in _found) {
      if (best.any((other) => _alike(other, voicing))) continue;
      best.add(voicing);
      if (best.length == _count) break;
    }
    return best;
  }

  /// The same but for silent strings and one other: not worth showing both.
  static bool _alike(Voicing a, Voicing b) {
    var different = 0;
    for (final (i, fret) in a.frets.indexed) {
      final other = b.frets[i];
      if (fret != null && other != null && fret != other) different++;
    }
    return different < 2;
  }

  /// Tries everything on [string] and the next ones. The strings that sound
  /// are side by side: a strum cannot skip one.
  void _extend(List<int?> frets, int string, int sounding, int low, int high) {
    if (string == open.length) {
      if (sounding >= _fewest) _keep(frets);
      return;
    }
    if (sounding == 0 && open.length - string > _fewest) {
      _extend(frets, string + 1, 0, low, high);
    }
    if (sounding >= _fewest && chord.type == ChordType.power) _keep(frets);
    for (var fret = 0; fret <= _highestFret; fret++) {
      if (!_tones.contains((open[string] + fret) % 12)) continue;
      final newLow = fret == 0 ? low : math.min(low, fret);
      final newHigh = math.max(high, fret);
      if (newHigh - newLow > _reach) continue;
      frets[string] = fret;
      _extend(frets, string + 1, sounding + 1, newLow, newHigh);
      frets[string] = null;
    }
  }

  void _keep(List<int?> candidate) {
    final heard = <int>{
      for (final (i, fret) in candidate.indexed)
        if (fret != null) (open[i] + fret) % 12,
    };
    var missing = 0.0;
    for (final (i, tone) in _tones.indexed) {
      if (heard.contains(tone)) continue;
      // Rich chords do without their perfect fifth, and without their root
      // when there are fewer strings than notes.
      if (chord.type.intervals[i] == 7 && _tones.length > 3) {
        missing += 1.5;
      } else if (i == 0 && _tones.length > _strings) {
        missing += 2;
      } else {
        return;
      }
    }
    final frets = [...candidate];
    if (firstString > 0 && _tones.contains(open.first % 12)) frets[0] = 0;
    final voicing = Voicing(frets);
    if (voicing.playable) _found.add((missing + _difficulty(voicing), voicing));
  }

  /// The lower, the more usual: near the nut, open strings, few fingers, and
  /// the root in the bass where there is one.
  double _difficulty(Voicing voicing) {
    final frets = voicing.frets.sublist(firstString);
    final (lowest, highest) = (voicing.lowest, voicing.highest);
    final fingers = voicing.fingers.nonNulls.toSet().length;
    final silent = frets.where((f) => f == null).length;
    final opened = frets.where((f) => f == 0).length;
    final large = _strings > 4;
    var result = highest * 0.8 + fingers * 0.5 + (highest - lowest) * 0.5;
    if (voicing.barre != null) result += 1.5;
    // Arching over an open string without touching it is hard.
    if (_opensBetween(frets)) {
      if (highest > 2 && fingers == 4) result += 3.2;
      if (highest > 3) result += 1.5;
    }
    // Open strings far from the hand sound out of place.
    if ((large ? highest : lowest) > 3) result += opened * 1.5;

    final first = frets.indexWhere((f) => f != null);
    if (chord.type == ChordType.power) {
      // Three low strings on a guitar, as many as possible on the others.
      result += large ? (silent - _strings + 3).abs() * 0.7 : silent * 1.0;
      if (large) result += first * 1.5;
    } else {
      result += silent * 1.0;
    }
    if (large) {
      int interval(int string) =>
          (open[firstString + string] + frets[string]! - chord.root) % 12;
      if (interval(first) != 0) result += 6;
      // The third or the fifth next: fuller than a note of color.
      if (const {3, 4, 6, 7, 8}.contains(interval(first + 1))) result -= 1.1;
    }
    return result;
  }

  static bool _opensBetween(List<int?> frets) {
    bool pressed(int? fret) => fret != null && fret > 0;
    final first = frets.indexWhere(pressed);
    return first >= 0 &&
        frets.sublist(first, frets.lastIndexWhere(pressed)).contains(0);
  }
}
