import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const icelandic = Translation(
  languageName: 'Íslenska',
  naming: NoteNaming.german,
  start: 'Byrja að stilla',
  stop: 'Stöðva',
  playString: 'Spilaðu á streng',
  playNote: 'Spilaðu nótu',
  microphoneUse:
      'Hljóðneminn er aðeins notaður til að þekkja nótuna. Ekkert er tekið upp eða sent.',
  inTune: 'Rétt stilltur',
  tooLow: 'Of lágt: hertu',
  tooHigh: 'Of hátt: slakaðu',
  allTuned: 'Allir strengir eru rétt stilltir',
  auto: 'Sjálfvirkt',
  autoHint: 'Þekkja strenginn sem spilað er á',
  referenceTone: 'Viðmiðunartónn',
  stopTone: 'Stöðva tóninn',
  toneFailed: 'Ekki er hægt að spila tóninn. Athugaðu hljóðúttakið.',
  microphoneDenied:
      'Leyfðu hljóðnemann í stillingum tækisins eða vafrans og reyndu aftur.',
  microphoneUnavailable:
      'Ekkert hljóð berst frá hljóðnemanum. Athugaðu hvort hann er tengdur.',
  instrument: 'Hljóðfæri',
  tuning: 'Stilling',
  settings: 'Stillingar',
  language: 'Tungumál',
  deviceLanguage: 'Tungumál tækisins',
  noteNames: 'Heiti nótna',
  byLanguage: 'Eftir tungumáli',
  referencePitch: 'Tíðni A4',
  lower: 'Lækka',
  higher: 'Hækka',
  license:
      'Frjáls hugbúnaður (GNU GPL v3). Engar auglýsingar, enginn aðgangur, engin rakning.',
  instruments: {
    InstrumentId.chromatic: 'Krómatísk (allar nótur)',
    InstrumentId.guitar: 'Gítar',
    InstrumentId.guitar7: '7 strengja gítar',
    InstrumentId.bass: 'Bassi',
    InstrumentId.bass5: '5 strengja bassi',
    InstrumentId.ukulele: 'Úkúlele',
    InstrumentId.baritoneUkulele: 'Barítónúkúlele',
    InstrumentId.violin: 'Fiðla',
    InstrumentId.viola: 'Víóla',
    InstrumentId.cello: 'Selló',
    InstrumentId.doubleBass: 'Kontrabassi',
    InstrumentId.mandolin: 'Mandólín',
    InstrumentId.banjo: '5 strengja banjó',
  },
  tunings: {
    TuningId.standard: 'Venjuleg',
    TuningId.halfStepDown: 'Hálftóni neðar',
    TuningId.wholeStepDown: 'Heiltóni neðar',
    TuningId.lowG: 'Djúpt G',
    TuningId.dTuning: 'D-stilling',
    TuningId.solo: 'Einleiks',
  },
);
