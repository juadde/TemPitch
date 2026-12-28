import 'dart:math' as math;

/// How notes are written.
enum NoteNaming {
  /// C D E F G A B
  english,

  /// Do Re Mi Fa Sol La Si
  solfege,

  /// C D E F G A H (B is B flat)
  german,
}

/// A note of the equal temperament, by its MIDI number (A4 is 69).
class Note {
  const Note(this.midi);

  /// Reads a scientific name: E2, F#3, Bb1.
  factory Note.parse(String name) {
    final match = RegExp(r'^([A-G])([#b]?)(-?\d)$').firstMatch(name);
    if (match == null) throw FormatException('Not a note', name);
    final step = _steps[match[1]]!;
    final accidental = switch (match[2]) { '#' => 1, 'b' => -1, _ => 0 };
    return Note(12 * (int.parse(match[3]!) + 1) + step + accidental);
  }

  /// The note closest to [frequency].
  factory Note.nearest(double frequency, {double a4 = defaultA4}) =>
      Note((69 + 12 * math.log(frequency / a4) / math.ln2).round());

  static const defaultA4 = 440.0;

  static const _steps = {
    'C': 0,
    'D': 2,
    'E': 4,
    'F': 5,
    'G': 7,
    'A': 9,
    'B': 11,
  };

  static const _names = {
    NoteNaming.english: [
      'C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B', //
    ],
    NoteNaming.german: [
      'C', 'Cis', 'D', 'Dis', 'E', 'F', 'Fis', 'G', 'Gis', 'A', 'B', 'H', //
    ],
  };

  final int midi;

  int get octave => midi ~/ 12 - 1;

  /// Position in the scale of each semitone; negative for the sharp of it.
  static const _solfege = [1, -1, 2, -2, 3, 4, -4, 5, -5, 6, -6, 7];

  /// Name without the octave. [solfege]: the seven syllables, as written in
  /// the language of the user.
  String name(NoteNaming naming, {String solfege = 'Do Re Mi Fa Sol La Si'}) {
    if (naming != NoteNaming.solfege) return _names[naming]![midi % 12];
    final position = _solfege[midi % 12];
    final syllable = solfege.split(' ')[position.abs() - 1];
    return position < 0 ? '$syllable♯' : syllable;
  }

  /// Name of the [step] of the scale of C (0 to 6), raised (1) or lowered
  /// (-1) by [accidental].
  static String spell(
    int step,
    int accidental,
    NoteNaming naming, {
    String solfege = 'Do Re Mi Fa Sol La Si',
  }) {
    if (naming == NoteNaming.german) {
      final letter = 'CDEFGAH'[step];
      return switch (accidental) {
        1 => '${letter}is',
        -1 when letter == 'H' => 'B',
        -1 when letter == 'E' || letter == 'A' => '${letter}s',
        -1 => '${letter}es',
        _ => letter,
      };
    }
    final letter = naming == NoteNaming.solfege
        ? solfege.split(' ')[step]
        : 'CDEFGAB'[step];
    return letter + switch (accidental) { 1 => '♯', -1 => '♭', _ => '' };
  }

  double frequency({double a4 = defaultA4}) =>
      a4 * math.pow(2, (midi - 69) / 12);

  /// How far [frequency] is from this note, in hundredths of a semitone:
  /// negative when it is too low.
  double centsFrom(double frequency, {double a4 = defaultA4}) =>
      1200 * math.log(frequency / this.frequency(a4: a4)) / math.ln2;

  @override
  bool operator ==(Object other) => other is Note && other.midi == midi;

  @override
  int get hashCode => midi.hashCode;

  @override
  String toString() => '${name(NoteNaming.english)}$octave';
}
