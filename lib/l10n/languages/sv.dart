import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const sv = Translation(
  languageName: 'Svenska',
  naming: NoteNaming.english,
  start: 'Börja stämma',
  stop: 'Stopp',
  playString: 'Spela en sträng',
  playNote: 'Spela en ton',
  microphoneUse:
      'Mikrofonen används bara för att känna igen tonen. Inget spelas in eller skickas.',
  inTune: 'Stämd',
  tooLow: 'För lågt: spänn',
  tooHigh: 'För högt: lossa',
  allTuned: 'Alla strängar är stämda',
  auto: 'Auto',
  autoHint: 'Känn igen strängen som spelas',
  referenceTone: 'Referenston',
  stopTone: 'Stoppa tonen',
  toneFailed: 'Tonen kan inte spelas. Kontrollera ljudutgången.',
  microphoneDenied:
      'Tillåt mikrofonen i enhetens eller webbläsarens inställningar och försök igen.',
  microphoneUnavailable:
      'Inget ljud från mikrofonen. Kontrollera att den är ansluten.',
  instrument: 'Instrument',
  tuning: 'Stämning',
  settings: 'Inställningar',
  language: 'Språk',
  deviceLanguage: 'Enhetens språk',
  noteNames: 'Tonnamn',
  byLanguage: 'Enligt språket',
  referencePitch: 'Frekvens för A4',
  lower: 'Lägre',
  higher: 'Högre',
  license:
      'Fri programvara (GNU GPL v3). Inga annonser, inget konto, ingen spårning.',
  instruments: {
    InstrumentId.chromatic: 'Kromatisk (alla toner)',
    InstrumentId.guitar: 'Gitarr',
    InstrumentId.guitar7: '7-strängad gitarr',
    InstrumentId.bass: 'Bas',
    InstrumentId.bass5: '5-strängad bas',
    InstrumentId.ukulele: 'Ukulele',
    InstrumentId.baritoneUkulele: 'Barytonukulele',
    InstrumentId.violin: 'Fiol',
    InstrumentId.viola: 'Altfiol',
    InstrumentId.cello: 'Cello',
    InstrumentId.doubleBass: 'Kontrabas',
    InstrumentId.mandolin: 'Mandolin',
    InstrumentId.banjo: '5-strängad banjo',
  },
  tunings: {
    TuningId.standard: 'Standard',
    TuningId.halfStepDown: 'Ett halvt tonsteg ner',
    TuningId.wholeStepDown: 'Ett helt tonsteg ner',
    TuningId.lowG: 'Lågt G',
    TuningId.dTuning: 'D-stämning',
    TuningId.solo: 'Solo',
  },
);
