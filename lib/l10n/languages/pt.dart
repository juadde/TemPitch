import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const pt = Translation(
  languageName: 'Português',
  naming: NoteNaming.solfege,
  solfege: 'Dó Ré Mi Fá Sol Lá Si',
  start: 'Começar a afinar',
  stop: 'Parar',
  playString: 'Toque uma corda',
  playNote: 'Toque uma nota',
  microphoneUse:
      'O microfone serve apenas para reconhecer a nota. Nada é gravado nem enviado.',
  inTune: 'Afinada',
  tooLow: 'Baixa: aperte',
  tooHigh: 'Alta: afrouxe',
  allTuned: 'Todas as cordas estão afinadas',
  auto: 'Auto',
  autoHint: 'Reconhecer a corda tocada',
  referenceTone: 'Nota de referência',
  stopTone: 'Parar a nota',
  toneFailed: 'Não é possível tocar a nota. Verifique a saída de som.',
  microphoneDenied:
      'Permita o microfone nas configurações do dispositivo ou do navegador e tente novamente.',
  microphoneUnavailable:
      'Nenhum som do microfone. Verifique se está conectado.',
  instrument: 'Instrumento',
  tuning: 'Afinação',
  settings: 'Configurações',
  language: 'Idioma',
  deviceLanguage: 'Idioma do dispositivo',
  noteNames: 'Nomes das notas',
  byLanguage: 'Conforme o idioma',
  referencePitch: 'Frequência do lá (A4)',
  lower: 'Baixar',
  higher: 'Subir',
  license:
      'Software livre (GNU GPL v3). Sem anúncios, sem conta, sem rastreadores.',
  instruments: {
    InstrumentId.chromatic: 'Cromático (qualquer nota)',
    InstrumentId.guitar: 'Violão / guitarra',
    InstrumentId.guitar7: 'Guitarra de 7 cordas',
    InstrumentId.bass: 'Baixo',
    InstrumentId.bass5: 'Baixo de 5 cordas',
    InstrumentId.ukulele: 'Ukulele',
    InstrumentId.baritoneUkulele: 'Ukulele barítono',
    InstrumentId.violin: 'Violino',
    InstrumentId.viola: 'Viola de arco',
    InstrumentId.cello: 'Violoncelo',
    InstrumentId.doubleBass: 'Contrabaixo',
    InstrumentId.mandolin: 'Bandolim',
    InstrumentId.banjo: 'Banjo de 5 cordas',
  },
  tunings: {
    TuningId.standard: 'Padrão',
    TuningId.halfStepDown: 'Meio tom abaixo',
    TuningId.wholeStepDown: 'Um tom abaixo',
    TuningId.lowG: 'Sol grave',
    TuningId.dTuning: 'Afinação em ré',
    TuningId.solo: 'Solo',
  },
);
