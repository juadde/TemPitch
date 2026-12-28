import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const eu = Translation(
  languageName: 'Euskara',
  naming: NoteNaming.solfege,
  start: 'Hasi afinatzen',
  stop: 'Gelditu',
  playString: 'Jo soka bat',
  playNote: 'Jo nota bat',
  microphoneUse:
      'Mikrofonoa nota ezagutzeko bakarrik erabiltzen da. Ez da ezer grabatzen, ezta bidaltzen ere.',
  inTune: 'Afinatuta',
  tooLow: 'Baxuegi: tenkatu',
  tooHigh: 'Altuegi: lasaitu',
  allTuned: 'Soka guztiak afinatuta daude',
  auto: 'Auto',
  autoHint: 'Ezagutu jotzen den soka',
  referenceTone: 'Erreferentziako nota',
  stopTone: 'Gelditu nota',
  toneFailed: 'Ezin da nota jo. Egiaztatu audio-irteera.',
  microphoneDenied:
      'Baimendu mikrofonoa gailuaren edo nabigatzailearen ezarpenetan, eta saiatu berriro.',
  microphoneUnavailable:
      'Ez dator soinurik mikrofonotik. Egiaztatu konektatuta dagoela.',
  instrument: 'Instrumentua',
  tuning: 'Afinazioa',
  settings: 'Ezarpenak',
  language: 'Hizkuntza',
  deviceLanguage: 'Gailuaren hizkuntza',
  noteNames: 'Noten izenak',
  byLanguage: 'Hizkuntzaren arabera',
  referencePitch: 'La notaren maiztasuna (A4)',
  lower: 'Jaitsi',
  higher: 'Igo',
  license:
      'Software librea (GNU GPL v3). Iragarkirik, konturik eta jarraipenik gabe.',
  instruments: {
    InstrumentId.chromatic: 'Kromatikoa (edozein nota)',
    InstrumentId.guitar: 'Gitarra',
    InstrumentId.guitar7: '7 sokako gitarra',
    InstrumentId.bass: 'Baxua',
    InstrumentId.bass5: '5 sokako baxua',
    InstrumentId.ukulele: 'Ukelelea',
    InstrumentId.baritoneUkulele: 'Ukelele baritonoa',
    InstrumentId.violin: 'Biolina',
    InstrumentId.viola: 'Biola',
    InstrumentId.cello: 'Biolontxeloa',
    InstrumentId.doubleBass: 'Kontrabaxua',
    InstrumentId.mandolin: 'Mandolina',
    InstrumentId.banjo: '5 sokako banjoa',
  },
  tunings: {
    TuningId.standard: 'Estandarra',
    TuningId.halfStepDown: 'Tonu erdi beherago',
    TuningId.wholeStepDown: 'Tonu bat beherago',
    TuningId.lowG: 'Sol grabea',
    TuningId.dTuning: 'Re afinazioa',
    TuningId.solo: 'Bakarlaria',
  },
);
