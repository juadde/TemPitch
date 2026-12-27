import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const nl = Translation(
  languageName: 'Nederlands',
  naming: NoteNaming.english,
  start: 'Begin met stemmen',
  stop: 'Stop',
  playString: 'Speel een snaar',
  playNote: 'Speel een noot',
  microphoneUse:
      'De microfoon dient alleen om de noot te herkennen. Er wordt niets opgenomen of verzonden.',
  inTune: 'Zuiver',
  tooLow: 'Te laag: aanspannen',
  tooHigh: 'Te hoog: losser',
  allTuned: 'Alle snaren zijn gestemd',
  auto: 'Auto',
  autoHint: 'Gespeelde snaar herkennen',
  referenceTone: 'Referentietoon',
  stopTone: 'Toon stoppen',
  toneFailed:
      'De toon kan niet worden afgespeeld. Controleer de geluidsuitvoer.',
  microphoneDenied:
      'Sta de microfoon toe in de instellingen van je apparaat of browser en probeer het opnieuw.',
  microphoneUnavailable:
      'Geen geluid van de microfoon. Controleer of die is aangesloten.',
  instrument: 'Instrument',
  tuning: 'Stemming',
  settings: 'Instellingen',
  language: 'Taal',
  deviceLanguage: 'Taal van het apparaat',
  noteNames: 'Nootnamen',
  byLanguage: 'Volgens de taal',
  referencePitch: 'Toonhoogte van A4',
  lower: 'Lager',
  higher: 'Hoger',
  license:
      'Vrije software (GNU GPL v3). Geen advertenties, account of trackers.',
  instruments: {
    InstrumentId.chromatic: 'Chromatisch (elke noot)',
    InstrumentId.guitar: 'Gitaar',
    InstrumentId.guitar7: '7-snarige gitaar',
    InstrumentId.bass: 'Basgitaar',
    InstrumentId.bass5: '5-snarige basgitaar',
    InstrumentId.ukulele: 'Ukelele',
    InstrumentId.baritoneUkulele: 'Baritonukelele',
    InstrumentId.violin: 'Viool',
    InstrumentId.viola: 'Altviool',
    InstrumentId.cello: 'Cello',
    InstrumentId.doubleBass: 'Contrabas',
    InstrumentId.mandolin: 'Mandoline',
    InstrumentId.banjo: '5-snarige banjo',
  },
  tunings: {
    TuningId.standard: 'Standaard',
    TuningId.halfStepDown: 'Halve toon lager',
    TuningId.wholeStepDown: 'Hele toon lager',
    TuningId.lowG: 'Lage G',
    TuningId.dTuning: 'D-stemming',
    TuningId.solo: 'Solo',
  },
);
