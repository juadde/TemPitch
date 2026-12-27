import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const ro = Translation(
  languageName: 'Română',
  naming: NoteNaming.solfege,
  start: 'Începe acordarea',
  stop: 'Oprește',
  playString: 'Cântă o coardă',
  playNote: 'Cântă o notă',
  microphoneUse:
      'Microfonul servește doar la recunoașterea notei. Nimic nu este înregistrat sau trimis.',
  inTune: 'Acordată',
  tooLow: 'Prea jos: întinde',
  tooHigh: 'Prea sus: slăbește',
  allTuned: 'Toate coardele sunt acordate',
  auto: 'Auto',
  autoHint: 'Recunoaște coarda cântată',
  referenceTone: 'Notă de referință',
  stopTone: 'Oprește nota',
  toneFailed: 'Nota nu poate fi redată. Verifică ieșirea audio.',
  microphoneDenied:
      'Permite microfonul în setările dispozitivului sau ale browserului, apoi încearcă din nou.',
  microphoneUnavailable:
      'Niciun sunet de la microfon. Verifică dacă este conectat.',
  instrument: 'Instrument',
  tuning: 'Acordaj',
  settings: 'Setări',
  language: 'Limbă',
  deviceLanguage: 'Limba dispozitivului',
  noteNames: 'Numele notelor',
  byLanguage: 'După limbă',
  referencePitch: 'Frecvența lui la (A4)',
  lower: 'Coboară',
  higher: 'Ridică',
  license:
      'Software liber (GNU GPL v3). Fără reclame, fără cont, fără urmărire.',
  instruments: {
    InstrumentId.chromatic: 'Cromatic (orice notă)',
    InstrumentId.guitar: 'Chitară',
    InstrumentId.guitar7: 'Chitară cu 7 coarde',
    InstrumentId.bass: 'Chitară bas',
    InstrumentId.bass5: 'Chitară bas cu 5 coarde',
    InstrumentId.ukulele: 'Ukulele',
    InstrumentId.baritoneUkulele: 'Ukulele bariton',
    InstrumentId.violin: 'Vioară',
    InstrumentId.viola: 'Violă',
    InstrumentId.cello: 'Violoncel',
    InstrumentId.doubleBass: 'Contrabas',
    InstrumentId.mandolin: 'Mandolină',
    InstrumentId.banjo: 'Banjo cu 5 coarde',
  },
  tunings: {
    TuningId.standard: 'Standard',
    TuningId.halfStepDown: 'Cu un semiton mai jos',
    TuningId.wholeStepDown: 'Cu un ton mai jos',
    TuningId.lowG: 'Sol grav',
    TuningId.dTuning: 'Acordaj în re',
    TuningId.solo: 'Solo',
  },
);
