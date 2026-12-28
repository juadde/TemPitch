import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/music/instruments.dart';
import 'package:tempitch/music/note.dart';

void main() {
  test('frequencies', () {
    expect(Note.parse('A4').frequency(), 440);
    expect(Note.parse('A4').frequency(a4: 442), 442);
    expect(Note.parse('E2').frequency(), closeTo(82.407, 0.001));
    expect(Note.parse('B0').frequency(), closeTo(30.868, 0.001));
  });

  test('parse', () {
    expect(Note.parse('A4').midi, 69);
    expect(Note.parse('C4').midi, 60);
    expect(Note.parse('Eb2'), Note.parse('D#2'));
    expect(Note.parse('B0').octave, 0);
    expect(() => Note.parse('H2'), throwsFormatException);
  });

  test('nearest note and distance', () {
    expect(Note.nearest(440), const Note(69));
    expect(Note.nearest(445), const Note(69));
    expect(Note.nearest(455), const Note(70));
    expect(Note.nearest(440, a4: 415), const Note(70));
    expect(const Note(69).centsFrom(440), 0);
    expect(const Note(69).centsFrom(466.164), closeTo(100, 0.01));
    expect(const Note(69).centsFrom(430), lessThan(0));
  });

  test('names', () {
    final notes = [for (var midi = 60; midi < 72; midi++) Note(midi)];
    String names(NoteNaming naming) =>
        notes.map((note) => note.name(naming)).join(' ');
    expect(names(NoteNaming.english), 'C C♯ D D♯ E F F♯ G G♯ A A♯ B');
    expect(names(NoteNaming.german), 'C Cis D Dis E F Fis G Gis A B H');
    expect(
      names(NoteNaming.solfege),
      'Do Do♯ Re Re♯ Mi Fa Fa♯ Sol Sol♯ La La♯ Si',
    );
    expect(
      const Note(63).name(NoteNaming.solfege, solfege: 'Do Ré Mi Fa Sol La Si'),
      'Ré♯',
    );
  });

  test('instruments', () {
    expect(
      instruments.map((i) => i.id).toSet(),
      InstrumentId.values.toSet(),
    );
    final strings = {
      for (final i in instruments)
        if (!i.isChromatic) i.id: i.tunings.first.strings.length,
    };
    expect(strings, {
      InstrumentId.guitar: 6,
      InstrumentId.guitar7: 7,
      InstrumentId.bass: 4,
      InstrumentId.bass5: 5,
      InstrumentId.ukulele: 4,
      InstrumentId.baritoneUkulele: 4,
      InstrumentId.violin: 4,
      InstrumentId.viola: 4,
      InstrumentId.cello: 4,
      InstrumentId.doubleBass: 4,
      InstrumentId.mandolin: 4,
      InstrumentId.banjo: 5,
    });
    for (final i in instruments) {
      for (final tuning in i.tunings) {
        expect(tuning.strings.length, i.tunings.first.strings.length,
            reason: '${i.id} ${tuning.id}');
      }
      expect(i.tunings.map((t) => t.id).toSet().length, i.tunings.length);
    }
  });

  test('unknown names give the guitar and the first tuning', () {
    expect(Instrument.byName(null).id, InstrumentId.guitar);
    expect(Instrument.byName('kazoo').id, InstrumentId.guitar);
    expect(
      Instrument.byName('ukulele').tuning(TuningId.dadgad)!.id,
      TuningId.standard,
    );
    expect(Instrument.byName('chromatic').tuning(null), isNull);
  });
}
