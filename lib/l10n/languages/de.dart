import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const de = Translation(
  languageName: 'Deutsch',
  naming: NoteNaming.german,
  start: 'Stimmen',
  stop: 'Stopp',
  playString: 'Spiele eine Saite',
  playNote: 'Spiele einen Ton',
  microphoneUse:
      'Das Mikrofon dient nur dazu, den Ton zu erkennen. Nichts wird gespeichert oder gesendet.',
  inTune: 'Gestimmt',
  tooLow: 'Zu tief: spannen',
  tooHigh: 'Zu hoch: lockern',
  allTuned: 'Alle Saiten sind gestimmt',
  auto: 'Auto',
  autoHint: 'Gespielte Saite erkennen',
  referenceTone: 'Referenzton',
  stopTone: 'Ton stoppen',
  toneFailed: 'Der Ton kann nicht abgespielt werden. Prüfe die Audioausgabe.',
  microphoneDenied:
      'Erlaube das Mikrofon in den Einstellungen des Geräts oder Browsers und versuche es erneut.',
  microphoneUnavailable:
      'Kein Ton vom Mikrofon. Prüfe, ob es angeschlossen ist.',
  instrument: 'Instrument',
  tuning: 'Stimmung',
  settings: 'Einstellungen',
  language: 'Sprache',
  deviceLanguage: 'Gerätesprache',
  noteNames: 'Notennamen',
  byLanguage: 'Je nach Sprache',
  referencePitch: 'Kammerton a¹ (A4)',
  lower: 'Tiefer',
  higher: 'Höher',
  license:
      'Freie Software (GNU GPL v3). Keine Werbung, kein Konto, kein Tracking.',
  instruments: {
    InstrumentId.chromatic: 'Chromatisch (alle Töne)',
    InstrumentId.guitar: 'Gitarre',
    InstrumentId.guitar7: '7-saitige Gitarre',
    InstrumentId.bass: 'Bass',
    InstrumentId.bass5: '5-saitiger Bass',
    InstrumentId.ukulele: 'Ukulele',
    InstrumentId.baritoneUkulele: 'Bariton-Ukulele',
    InstrumentId.violin: 'Geige',
    InstrumentId.viola: 'Bratsche',
    InstrumentId.cello: 'Cello',
    InstrumentId.doubleBass: 'Kontrabass',
    InstrumentId.mandolin: 'Mandoline',
    InstrumentId.banjo: '5-saitiges Banjo',
  },
  tunings: {
    TuningId.standard: 'Standard',
    TuningId.halfStepDown: 'Halbton tiefer',
    TuningId.wholeStepDown: 'Ganzton tiefer',
    TuningId.lowG: 'Tiefes G',
    TuningId.dTuning: 'D-Stimmung',
    TuningId.solo: 'Solostimmung',
  },
);
