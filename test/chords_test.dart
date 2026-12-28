import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/audio/pitch_detector.dart';
import 'package:tempitch/l10n/app_strings.dart';
import 'package:tempitch/music/chords.dart';
import 'package:tempitch/music/instruments.dart';
import 'package:tempitch/music/note.dart';
import 'package:tempitch/state/chords.dart';
import 'package:tempitch/state/settings.dart';

import 'fakes.dart';
import 'signals.dart';

/// "F#m7" and the like.
Chord chord(String name) {
  final root = RegExp('^[A-G][#b]?').stringMatch(name)!;
  final symbol = name.substring(root.length);
  return Chord(
    Note.parse('${root}4').midi % 12,
    ChordType.values.firstWhere((t) => t.symbol == symbol),
  );
}

List<Voicing> voicings(String instrument, String name, [TuningId? tuning]) {
  final i = Instrument.byName(instrument);
  return voicingsFor(i, i.tuning(tuning)!, chord(name));
}

void main() {
  // What every chord book shows first.
  const usual = {
    'guitar': {
      'C': 'x32010', 'D': 'xx0232', 'E': '022100', 'F': '133211', //
      'G': '320003', 'A': 'x02220', 'B': 'x24442', 'Bb': 'x13331',
      'Am': 'x02210', 'Bm': 'x24432', 'Cm': 'x35543', 'Dm': 'xx0231',
      'Em': '022000', 'Fm': '133111', 'F#m': '244222', 'Gm': '355333',
      'A7': 'x02020', 'B7': 'x21202', 'C7': 'x32310', 'D7': 'xx0212',
      'E7': '020100', 'G7': '320001', 'Am7': 'x02010', 'Dm7': 'xx0211',
      'Em7': '020000', 'Amaj7': 'x02120', 'Cmaj7': 'x32000',
      'Dmaj7': 'xx0222', 'Asus2': 'x02200', 'Asus4': 'x02230',
      'Dsus2': 'xx0230', 'Dsus4': 'xx0233', 'Esus4': '022200',
      'Cadd9': 'x32030', 'E5': '022xxx', 'A5': 'x022xx', 'G5': '355xxx',
    },
    'ukulele': {
      'C': '0003', 'D': '2220', 'F': '2010', 'G': '0232', 'A': '2100', //
      'Bb': '3211', 'B': '4322', 'Eb': '0331', 'Am': '2000', 'Bm': '4222',
      'Cm': '0333', 'Dm': '2210', 'Em': '0432', 'Fm': '1013', 'Gm': '0231',
      'A7': '0100', 'B7': '2322', 'C7': '0001', 'D7': '2223', 'E7': '1202',
      'F7': '2313', 'G7': '0212', 'Am7': '0000', 'Cmaj7': '0002',
      'Gsus4': '0233', 'C9': '0201',
    },
    'mandolin': {'G': '0023', 'C': '0230', 'D': '2002', 'Am': '2230'},
    'baritoneUkulele': {'G': '0003', 'D': '0232', 'Em': '2000', 'C': '2010'},
    'banjo': {'G': '00000', 'C': '02012', 'Em': '02002'},
  };

  for (final MapEntry(key: instrument, value: chords) in usual.entries) {
    test('$instrument: the usual shapes come first', () {
      expect(
        {
          for (final name in chords.keys)
            name: '${voicings(instrument, name).first}',
        },
        chords,
      );
    });
  }
  test('every chord can be played in every tuning, with the right notes', () {
    for (final instrument in chordInstruments) {
      for (final tuning in instrument.tunings) {
        for (final type in ChordType.values) {
          for (var root = 0; root < 12; root++) {
            final chord = Chord(root, type);
            final reason = '${instrument.id.name} ${tuning.id.name} $chord';
            final found = voicingsFor(instrument, tuning, chord);
            expect(found, isNotEmpty, reason: reason);
            expect(found.toSet().length, found.length, reason: reason);
            for (final voicing in found) {
              expect(voicing.frets.length, tuning.strings.length);
              expect(voicing.playable, isTrue, reason: '$reason $voicing');
              expect(voicing.highest - voicing.lowest, lessThan(6));
              final heard = {
                for (final note in voicing.notes(tuning)) note.midi % 12,
              };
              final tones = chord.pitchClasses.toSet();
              expect(tones, containsAll(heard), reason: '$reason $voicing');
              // Only the fifth or the root of a rich chord may be left out.
              final optional = {
                if (tones.length > 3 && type.intervals.contains(7))
                  (root + 7) % 12,
                if (tones.length > 4) root,
              };
              expect(optional, containsAll(tones.difference(heard)),
                  reason: '$reason $voicing');
            }
          }
        }
      }
    }
  });

  test('a finger is never in two places', () {
    for (final instrument in chordInstruments) {
      for (final tuning in instrument.tunings) {
        for (final type in ChordType.values) {
          for (var root = 0; root < 12; root++) {
            for (final Voicing(:frets, :fingers, :barre)
                in voicingsFor(instrument, tuning, Chord(root, type))) {
              final reason = '$frets $fingers';
              final used = <int>[];
              for (final (i, fret) in frets.indexed) {
                expect(fingers[i] != null, (fret ?? 0) > 0, reason: reason);
                if (fingers[i] case final finger?) used.add(finger);
              }
              if (barre case (final first, final last)?) {
                expect(fingers[first], 1);
                expect(fingers[last], 1);
                used.removeWhere((finger) => finger == 1);
              }
              expect(used.toSet().length, used.length, reason: reason);
              expect(used, everyElement(inInclusiveRange(1, 4)));
            }
          }
        }
      }
    }
  });

  test('fingers and barre', () {
    final c = Voicing(const [null, 3, 2, 0, 1, 0]);
    expect(c.fingers, [null, 3, 2, null, 1, null]);
    expect(c.barre, isNull);
    final f = Voicing(const [1, 3, 3, 2, 1, 1]);
    expect(f.fingers, [1, 3, 4, 2, 1, 1]);
    expect(f.barre, (0, 5));
    expect('$f', '133211');
    // Same fret, but an open string between: two fingers.
    final a7 = Voicing(const [null, 0, 2, 0, 2, 0]);
    expect(a7.fingers, [null, null, 1, null, 2, null]);
    expect(a7.barre, isNull);
    expect(Voicing(const [1, 2, 3, 4, 5, 6]).playable, isFalse);
    expect('${Voicing(const [null, 10, 12, 12, 12, 10])}', 'x-10-12-12-12-10');
    final open = Voicing(const [0, 0, 0, 0]);
    expect(open.fingers, everyElement(isNull));
    expect((open.lowest, open.highest), (0, 0));
  });

  test('the tuning changes the shapes', () {
    expect('${voicings('guitar', 'G', TuningId.openG).first}', 'x00000');
    expect('${voicings('guitar', 'D5', TuningId.dropD).first}', '000xxx');
    expect('${voicings('ukulele', 'D', TuningId.dTuning).first}', '0003');
  });

  test('the drone of the banjo is open or silent', () {
    expect(voicings('banjo', 'G').map((v) => v.frets.first), everyElement(0));
    expect(voicings('banjo', 'D').map((v) => v.frets.first),
        everyElement(isNull));
  });

  test('saves and reads a chord', () {
    for (final type in ChordType.values) {
      final chord = Chord(11, type);
      expect(Chord.parse(chord.id), chord);
    }
    for (final id in ['', '3', '12:major', '-1:major', '0:jazz', '0:major:x']) {
      expect(Chord.parse(id), isNull, reason: id);
    }
    expect(ChordType.values.map((t) => t.symbol).toSet().length,
        ChordType.values.length);
  });

  test('names, as musicians write them', () {
    String name(String tag, String symbol, [NoteNaming? naming]) =>
        AppStrings.forTag(tag).chordName(chord(symbol), naming);
    expect(name('en', 'Bbm7'), 'B♭m7');
    expect(name('en', 'F#'), 'F♯');
    expect(name('de', 'Bb'), 'B');
    expect(name('de', 'Bm'), 'Hm');
    expect(name('de', 'Eb'), 'Es');
    expect(name('de', 'Ab7'), 'As7');
    expect(name('fr', 'Dm'), 'Rém');
    expect(name('fr', 'Ebmaj7'), 'Mi♭maj7');
    expect(name('fr', 'Am', NoteNaming.english), 'Am');
  });

  test('notes, as musicians write them', () {
    String notes(String tag, String symbol) =>
        AppStrings.forTag(tag).chordNotes(chord(symbol), null).join(' ');
    expect(notes('en', 'Cm'), 'C E♭ G');
    expect(notes('en', 'E'), 'E G♯ B');
    expect(notes('en', 'F#'), 'F♯ A♯ C♯');
    expect(notes('en', 'Bb7'), 'B♭ D F A♭');
    expect(notes('en', 'Cm7♭5'), 'C E♭ G♭ B♭');
    expect(notes('en', 'C#'), 'C♯ E♯ G♯');
    expect(notes('en', 'Eaug'), 'E G♯ B♯');
    expect(notes('en', 'D9'), 'D F♯ A C E');
    expect(notes('de', 'Gm'), 'G B D');
    expect(notes('de', 'Ab7'), 'As C Es Ges');
    expect(notes('fr', 'Dm7'), 'Ré Fa La Do');
    for (final type in ChordType.values) {
      for (var root = 0; root < 12; root++) {
        final names =
            Chord(root, type).noteNames(NoteNaming.english, solfege: '');
        expect(
          [
            for (final name in names)
              Note.parse('${name.replaceAll('♯', '#').replaceAll('♭', 'b')}4')
                      .midi %
                  12,
          ],
          Chord(root, type).pitchClasses,
        );
      }
    }
  });

  group('state', () {
    late Fakes fakes;
    Future<ProviderContainer> start([
      Map<String, Object> values = const {},
    ]) async {
      fakes = await Fakes.create(values);
      final container = ProviderContainer(overrides: fakes.overrides);
      addTearDown(container.dispose);
      return container;
    }

    test('favorites are kept', () async {
      var container = await start();
      container.read(favoriteChordsProvider.notifier)
        ..toggle(chord('Am'))
        ..toggle(chord('F'))
        ..toggle(chord('G7'))
        ..toggle(chord('F'));
      expect(container.read(favoriteChordsProvider), [chord('Am'), chord('G7')]);

      final saved = fakes.prefs.getStringList('favorite_chords')!;
      container = await start({'favorite_chords': saved});
      expect(container.read(favoriteChordsProvider), [chord('Am'), chord('G7')]);
    });

    test('unknown and repeated favorites are ignored', () async {
      final container = await start({
        'favorite_chords': ['9:minor', 'x', '0:jazz', '9:minor'],
      });
      expect(container.read(favoriteChordsProvider), [chord('Am')]);
    });

    test('remembers the chord, goes round its positions', () async {
      final container = await start({'chord': '9:minor'});
      final controller = container.read(chordsProvider.notifier);
      expect(container.read(chordsProvider).chord, chord('Am'));
      final count = container.read(voicingsProvider(chord('Am'))).length;
      expect(count, greaterThan(1));
      controller.move(-1);
      expect(container.read(chordsProvider).position, count - 1);
      controller.move(1);
      expect(container.read(chordsProvider).position, 0);
      controller
        ..move(1)
        ..select(chord('C'));
      expect(container.read(chordsProvider).position, 0);
      expect(fakes.prefs.getString('chord'), '0:major');
    });

    test('follows the instrument, else shows the guitar', () async {
      final container = await start({'instrument': 'ukulele', 'chord': '9:minor'});
      expect('${container.read(voicingsProvider(chord('C'))).first}', '0003');
      container.read(chordsProvider.notifier).move(1);
      container
          .read(selectionProvider.notifier)
          .setInstrument(Instrument.byName('violin'));
      expect(container.read(chordInstrumentProvider).instrument.id,
          InstrumentId.guitar);
      expect('${container.read(voicingsProvider(chord('C'))).first}', 'x32010');
      expect(container.read(chordsProvider).position, 0);
      expect(container.read(chordsProvider).chord, chord('Am'));
    });

    test('strums once, at the pitch of the user', () async {
      final container = await start({'instrument': 'ukulele', 'a4': 442});
      await container.read(chordsProvider.notifier).play();
      expect(fakes.player.looping, isFalse);
      // The first string, G4, before the next one starts.
      final samples = samplesOf(fakes.player.wav!);
      final pitch = PitchDetector(sampleRate: testRate, windowSize: 1024)
          .detect(Float64List.sublistView(samples, 200, 1224))!;
      expect(cents(pitch.frequency, 392 * 442 / 440), closeTo(0, 5));
    });

    test('says when it cannot play', () async {
      final container = await start();
      fakes.player.error = StateError('no output');
      await container.read(chordsProvider.notifier).play();
      expect(container.read(chordsProvider).failed, isTrue);
    });
  });
}
