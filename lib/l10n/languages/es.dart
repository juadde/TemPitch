import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const es = Translation(
  languageName: 'Español',
  naming: NoteNaming.solfege,
  start: 'Empezar a afinar',
  stop: 'Parar',
  playString: 'Toca una cuerda',
  playNote: 'Toca una nota',
  microphoneUse:
      'El micrófono solo sirve para reconocer la nota. No se graba ni se envía nada.',
  inTune: 'Afinada',
  tooLow: 'Baja: tensa',
  tooHigh: 'Alta: afloja',
  allTuned: 'Todas las cuerdas están afinadas',
  auto: 'Auto',
  autoHint: 'Reconocer la cuerda que suena',
  referenceTone: 'Nota de referencia',
  stopTone: 'Parar la nota',
  toneFailed: 'No se puede reproducir la nota. Comprueba la salida de audio.',
  microphoneDenied:
      'Permite el micrófono en los ajustes del dispositivo o del navegador e inténtalo de nuevo.',
  microphoneUnavailable:
      'No llega sonido del micrófono. Comprueba que está conectado.',
  instrument: 'Instrumento',
  tuning: 'Afinación',
  settings: 'Ajustes',
  language: 'Idioma',
  deviceLanguage: 'Idioma del dispositivo',
  noteNames: 'Nombres de las notas',
  byLanguage: 'Según el idioma',
  referencePitch: 'Frecuencia del la (A4)',
  lower: 'Bajar',
  higher: 'Subir',
  license:
      'Software libre (GNU GPL v3). Sin anuncios, sin cuenta, sin rastreadores.',
  instruments: {
    InstrumentId.chromatic: 'Cromático (cualquier nota)',
    InstrumentId.guitar: 'Guitarra',
    InstrumentId.guitar7: 'Guitarra de 7 cuerdas',
    InstrumentId.bass: 'Bajo',
    InstrumentId.bass5: 'Bajo de 5 cuerdas',
    InstrumentId.ukulele: 'Ukelele',
    InstrumentId.baritoneUkulele: 'Ukelele barítono',
    InstrumentId.violin: 'Violín',
    InstrumentId.viola: 'Viola',
    InstrumentId.cello: 'Violonchelo',
    InstrumentId.doubleBass: 'Contrabajo',
    InstrumentId.mandolin: 'Mandolina',
    InstrumentId.banjo: 'Banjo de 5 cuerdas',
  },
  tunings: {
    TuningId.standard: 'Estándar',
    TuningId.halfStepDown: 'Medio tono abajo',
    TuningId.wholeStepDown: 'Un tono abajo',
    TuningId.lowG: 'Sol grave',
    TuningId.dTuning: 'Afinación en re',
    TuningId.solo: 'Solista',
  },
);
