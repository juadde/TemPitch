import 'note.dart';

enum InstrumentId {
  chromatic,
  guitar,
  guitar7,
  bass,
  bass5,
  ukulele,
  baritoneUkulele,
  violin,
  viola,
  cello,
  doubleBass,
  mandolin,
  banjo,
}

enum TuningId {
  standard,
  halfStepDown,
  wholeStepDown,
  dropD,
  dropC,
  dadgad,
  openG,
  openD,
  openE,
  lowG,
  dTuning,
  solo,
  doubleC,
}

/// The notes of the open strings, in the order of the strings on the
/// instrument (lowest one first, except for re-entrant tunings).
class Tuning {
  const Tuning(this.id, this.notes);

  final TuningId id;

  /// Scientific names separated by spaces: "E2 A2 D3 G3 B3 E4".
  final String notes;

  List<Note> get strings => [for (final n in notes.split(' ')) Note.parse(n)];
}

class Instrument {
  const Instrument(this.id, this.tunings);

  final InstrumentId id;

  /// The usual one first; none for the chromatic tuner.
  final List<Tuning> tunings;

  bool get isChromatic => tunings.isEmpty;

  Tuning? tuning(TuningId? id) {
    for (final tuning in tunings) {
      if (tuning.id == id) return tuning;
    }
    return tunings.isEmpty ? null : tunings.first;
  }

  static Instrument byName(String? name) => instruments.firstWhere(
        (i) => i.id.name == name,
        orElse: () => instruments.firstWhere(
          (i) => i.id == InstrumentId.guitar,
        ),
      );
}

const instruments = [
  Instrument(InstrumentId.guitar, [
    Tuning(TuningId.standard, 'E2 A2 D3 G3 B3 E4'),
    Tuning(TuningId.dropD, 'D2 A2 D3 G3 B3 E4'),
    Tuning(TuningId.halfStepDown, 'Eb2 Ab2 Db3 Gb3 Bb3 Eb4'),
    Tuning(TuningId.wholeStepDown, 'D2 G2 C3 F3 A3 D4'),
    Tuning(TuningId.dropC, 'C2 G2 C3 F3 A3 D4'),
    Tuning(TuningId.dadgad, 'D2 A2 D3 G3 A3 D4'),
    Tuning(TuningId.openG, 'D2 G2 D3 G3 B3 D4'),
    Tuning(TuningId.openD, 'D2 A2 D3 F#3 A3 D4'),
    Tuning(TuningId.openE, 'E2 B2 E3 G#3 B3 E4'),
  ]),
  Instrument(InstrumentId.guitar7, [
    Tuning(TuningId.standard, 'B1 E2 A2 D3 G3 B3 E4'),
  ]),
  Instrument(InstrumentId.bass, [
    Tuning(TuningId.standard, 'E1 A1 D2 G2'),
    Tuning(TuningId.dropD, 'D1 A1 D2 G2'),
    Tuning(TuningId.halfStepDown, 'Eb1 Ab1 Db2 Gb2'),
  ]),
  Instrument(InstrumentId.bass5, [
    Tuning(TuningId.standard, 'B0 E1 A1 D2 G2'),
  ]),
  Instrument(InstrumentId.ukulele, [
    Tuning(TuningId.standard, 'G4 C4 E4 A4'),
    Tuning(TuningId.lowG, 'G3 C4 E4 A4'),
    Tuning(TuningId.dTuning, 'A4 D4 F#4 B4'),
  ]),
  Instrument(InstrumentId.baritoneUkulele, [
    Tuning(TuningId.standard, 'D3 G3 B3 E4'),
  ]),
  Instrument(InstrumentId.violin, [
    Tuning(TuningId.standard, 'G3 D4 A4 E5'),
  ]),
  Instrument(InstrumentId.viola, [
    Tuning(TuningId.standard, 'C3 G3 D4 A4'),
  ]),
  Instrument(InstrumentId.cello, [
    Tuning(TuningId.standard, 'C2 G2 D3 A3'),
  ]),
  Instrument(InstrumentId.doubleBass, [
    Tuning(TuningId.standard, 'E1 A1 D2 G2'),
    Tuning(TuningId.solo, 'F#1 B1 E2 A2'),
  ]),
  Instrument(InstrumentId.mandolin, [
    Tuning(TuningId.standard, 'G3 D4 A4 E5'),
  ]),
  Instrument(InstrumentId.banjo, [
    Tuning(TuningId.openG, 'G4 D3 G3 B3 D4'),
    Tuning(TuningId.doubleC, 'G4 C3 G3 C4 D4'),
  ]),
  Instrument(InstrumentId.chromatic, []),
];
