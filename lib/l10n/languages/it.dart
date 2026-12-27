import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const it = Translation(
  languageName: 'Italiano',
  naming: NoteNaming.solfege,
  start: 'Inizia ad accordare',
  stop: 'Ferma',
  playString: 'Suona una corda',
  playNote: 'Suona una nota',
  microphoneUse:
      'Il microfono serve solo a riconoscere la nota. Nulla viene registrato o inviato.',
  inTune: 'Intonata',
  tooLow: 'Bassa: tendi',
  tooHigh: 'Alta: allenta',
  allTuned: 'Tutte le corde sono intonate',
  auto: 'Auto',
  autoHint: 'Riconosci la corda suonata',
  referenceTone: 'Nota di riferimento',
  stopTone: 'Ferma la nota',
  toneFailed: 'Impossibile riprodurre la nota. Controlla l’uscita audio.',
  microphoneDenied:
      'Consenti il microfono nelle impostazioni del dispositivo o del browser, poi riprova.',
  microphoneUnavailable:
      'Nessun suono dal microfono. Controlla che sia collegato.',
  instrument: 'Strumento',
  tuning: 'Accordatura',
  settings: 'Impostazioni',
  language: 'Lingua',
  deviceLanguage: 'Lingua del dispositivo',
  noteNames: 'Nomi delle note',
  byLanguage: 'In base alla lingua',
  referencePitch: 'Frequenza del la (A4)',
  lower: 'Abbassa',
  higher: 'Alza',
  license:
      'Software libero (GNU GPL v3). Senza pubblicità, account o tracciamento.',
  instruments: {
    InstrumentId.chromatic: 'Cromatico (tutte le note)',
    InstrumentId.guitar: 'Chitarra',
    InstrumentId.guitar7: 'Chitarra a 7 corde',
    InstrumentId.bass: 'Basso',
    InstrumentId.bass5: 'Basso a 5 corde',
    InstrumentId.ukulele: 'Ukulele',
    InstrumentId.baritoneUkulele: 'Ukulele baritono',
    InstrumentId.violin: 'Violino',
    InstrumentId.viola: 'Viola',
    InstrumentId.cello: 'Violoncello',
    InstrumentId.doubleBass: 'Contrabbasso',
    InstrumentId.mandolin: 'Mandolino',
    InstrumentId.banjo: 'Banjo a 5 corde',
  },
  tunings: {
    TuningId.standard: 'Standard',
    TuningId.halfStepDown: 'Mezzo tono sotto',
    TuningId.wholeStepDown: 'Un tono sotto',
    TuningId.lowG: 'Sol basso',
    TuningId.dTuning: 'Accordatura in re',
    TuningId.solo: 'Da solista',
  },
);
