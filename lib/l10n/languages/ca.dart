import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const ca = Translation(
  languageName: 'Català',
  naming: NoteNaming.solfege,
  start: 'Comença a afinar',
  stop: 'Atura',
  playString: 'Toca una corda',
  playNote: 'Toca una nota',
  microphoneUse:
      'El micròfon només serveix per reconèixer la nota. No es grava ni s’envia res.',
  inTune: 'Afinada',
  tooLow: 'Baixa: tensa',
  tooHigh: 'Alta: afluixa',
  allTuned: 'Totes les cordes estan afinades',
  auto: 'Auto',
  autoHint: 'Reconeix la corda que sona',
  referenceTone: 'Nota de referència',
  stopTone: 'Atura la nota',
  toneFailed: 'No es pot reproduir la nota. Comprova la sortida d’àudio.',
  microphoneDenied:
      'Permet el micròfon a la configuració del dispositiu o del navegador i torna-ho a provar.',
  microphoneUnavailable:
      'No arriba so del micròfon. Comprova que està connectat.',
  instrument: 'Instrument',
  tuning: 'Afinació',
  settings: 'Configuració',
  language: 'Llengua',
  deviceLanguage: 'Llengua del dispositiu',
  noteNames: 'Noms de les notes',
  byLanguage: 'Segons la llengua',
  referencePitch: 'Freqüència del la (A4)',
  lower: 'Abaixa',
  higher: 'Apuja',
  license:
      'Programari lliure (GNU GPL v3). Sense anuncis, sense compte, sense rastrejadors.',
  instruments: {
    InstrumentId.chromatic: 'Cromàtic (qualsevol nota)',
    InstrumentId.guitar: 'Guitarra',
    InstrumentId.guitar7: 'Guitarra de 7 cordes',
    InstrumentId.bass: 'Baix',
    InstrumentId.bass5: 'Baix de 5 cordes',
    InstrumentId.ukulele: 'Ukulele',
    InstrumentId.baritoneUkulele: 'Ukulele baríton',
    InstrumentId.violin: 'Violí',
    InstrumentId.viola: 'Viola',
    InstrumentId.cello: 'Violoncel',
    InstrumentId.doubleBass: 'Contrabaix',
    InstrumentId.mandolin: 'Mandolina',
    InstrumentId.banjo: 'Banjo de 5 cordes',
  },
  tunings: {
    TuningId.standard: 'Estàndard',
    TuningId.halfStepDown: 'Mig to avall',
    TuningId.wholeStepDown: 'Un to avall',
    TuningId.lowG: 'Sol greu',
    TuningId.dTuning: 'Afinació en re',
    TuningId.solo: 'Solista',
  },
);
