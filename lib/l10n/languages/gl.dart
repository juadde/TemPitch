import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const gl = Translation(
  languageName: 'Galego',
  naming: NoteNaming.solfege,
  start: 'Comezar a afinar',
  stop: 'Parar',
  playString: 'Toca unha corda',
  playNote: 'Toca unha nota',
  microphoneUse:
      'O micrófono só serve para recoñecer a nota. Non se grava nin se envía nada.',
  inTune: 'Afinada',
  tooLow: 'Baixa: tensa',
  tooHigh: 'Alta: afrouxa',
  allTuned: 'Todas as cordas están afinadas',
  auto: 'Auto',
  autoHint: 'Recoñecer a corda que soa',
  referenceTone: 'Nota de referencia',
  stopTone: 'Parar a nota',
  toneFailed: 'Non se pode reproducir a nota. Comproba a saída de son.',
  microphoneDenied:
      'Permite o micrófono nos axustes do dispositivo ou do navegador e téntao de novo.',
  microphoneUnavailable:
      'Non chega son do micrófono. Comproba que está conectado.',
  instrument: 'Instrumento',
  tuning: 'Afinación',
  settings: 'Axustes',
  language: 'Idioma',
  deviceLanguage: 'Idioma do dispositivo',
  noteNames: 'Nomes das notas',
  byLanguage: 'Segundo o idioma',
  referencePitch: 'Frecuencia do la (A4)',
  lower: 'Baixar',
  higher: 'Subir',
  license:
      'Software libre (GNU GPL v3). Sen anuncios, sen conta, sen rastrexadores.',
  instruments: {
    InstrumentId.chromatic: 'Cromático (calquera nota)',
    InstrumentId.guitar: 'Guitarra',
    InstrumentId.guitar7: 'Guitarra de 7 cordas',
    InstrumentId.bass: 'Baixo',
    InstrumentId.bass5: 'Baixo de 5 cordas',
    InstrumentId.ukulele: 'Ukelele',
    InstrumentId.baritoneUkulele: 'Ukelele barítono',
    InstrumentId.violin: 'Violín',
    InstrumentId.viola: 'Viola',
    InstrumentId.cello: 'Violonchelo',
    InstrumentId.doubleBass: 'Contrabaixo',
    InstrumentId.mandolin: 'Mandolina',
    InstrumentId.banjo: 'Banjo de 5 cordas',
  },
  tunings: {
    TuningId.standard: 'Estándar',
    TuningId.halfStepDown: 'Medio ton abaixo',
    TuningId.wholeStepDown: 'Un ton abaixo',
    TuningId.lowG: 'Sol grave',
    TuningId.dTuning: 'Afinación en re',
    TuningId.solo: 'Solista',
  },
);
