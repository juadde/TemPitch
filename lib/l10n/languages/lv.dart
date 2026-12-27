import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const lv = Translation(
  languageName: 'Latviešu',
  naming: NoteNaming.german,
  start: 'Sākt skaņošanu',
  stop: 'Apturēt',
  playString: 'Uzspēlējiet stīgu',
  playNote: 'Uzspēlējiet noti',
  microphoneUse:
      'Mikrofons tiek izmantots tikai nots noteikšanai. Nekas netiek ierakstīts vai nosūtīts.',
  inTune: 'Uzskaņota',
  tooLow: 'Par zemu: savelciet',
  tooHigh: 'Par augstu: atlaidiet',
  allTuned: 'Visas stīgas ir uzskaņotas',
  auto: 'Auto',
  autoHint: 'Atpazīt spēlēto stīgu',
  referenceTone: 'Atskaites nots',
  stopTone: 'Apturēt noti',
  toneFailed: 'Noti nevar atskaņot. Pārbaudiet skaņas izvadi.',
  microphoneDenied:
      'Atļaujiet mikrofonu ierīces vai pārlūka iestatījumos un mēģiniet vēlreiz.',
  microphoneUnavailable:
      'No mikrofona nav skaņas. Pārbaudiet, vai tas ir pievienots.',
  instrument: 'Instruments',
  tuning: 'Skaņojums',
  settings: 'Iestatījumi',
  language: 'Valoda',
  deviceLanguage: 'Ierīces valoda',
  noteNames: 'Nošu nosaukumi',
  byLanguage: 'Atbilstoši valodai',
  referencePitch: 'A4 frekvence',
  lower: 'Zemāk',
  higher: 'Augstāk',
  license:
      'Brīvā programmatūra (GNU GPL v3). Bez reklāmām, konta un izsekošanas.',
  instruments: {
    InstrumentId.chromatic: 'Hromatisks (jebkura nots)',
    InstrumentId.guitar: 'Ģitāra',
    InstrumentId.guitar7: '7 stīgu ģitāra',
    InstrumentId.bass: 'Basģitāra',
    InstrumentId.bass5: '5 stīgu basģitāra',
    InstrumentId.ukulele: 'Ukulele',
    InstrumentId.baritoneUkulele: 'Baritona ukulele',
    InstrumentId.violin: 'Vijole',
    InstrumentId.viola: 'Alts',
    InstrumentId.cello: 'Čells',
    InstrumentId.doubleBass: 'Kontrabass',
    InstrumentId.mandolin: 'Mandolīna',
    InstrumentId.banjo: '5 stīgu bandžo',
  },
  tunings: {
    TuningId.standard: 'Standarta',
    TuningId.halfStepDown: 'Pustoni zemāk',
    TuningId.wholeStepDown: 'Toni zemāk',
    TuningId.lowG: 'Zemais G',
    TuningId.dTuning: 'D skaņojums',
    TuningId.solo: 'Solo',
  },
);
