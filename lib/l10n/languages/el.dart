import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const el = Translation(
  languageName: 'Ελληνικά',
  naming: NoteNaming.solfege,
  solfege: 'Ντο Ρε Μι Φα Σολ Λα Σι',
  start: 'Έναρξη κουρδίσματος',
  stop: 'Διακοπή',
  playString: 'Παίξτε μια χορδή',
  playNote: 'Παίξτε μια νότα',
  microphoneUse:
      'Το μικρόφωνο χρησιμεύει μόνο για την αναγνώριση της νότας. Τίποτα δεν ηχογραφείται ούτε αποστέλλεται.',
  inTune: 'Κουρδισμένη',
  tooLow: 'Πολύ χαμηλά: τεντώστε',
  tooHigh: 'Πολύ ψηλά: χαλαρώστε',
  allTuned: 'Όλες οι χορδές είναι κουρδισμένες',
  auto: 'Αυτόματα',
  autoHint: 'Αναγνώριση της χορδής που παίζεται',
  referenceTone: 'Νότα αναφοράς',
  stopTone: 'Διακοπή νότας',
  toneFailed:
      'Δεν είναι δυνατή η αναπαραγωγή της νότας. Ελέγξτε την έξοδο ήχου.',
  microphoneDenied:
      'Επιτρέψτε το μικρόφωνο στις ρυθμίσεις της συσκευής ή του προγράμματος περιήγησης και δοκιμάστε ξανά.',
  microphoneUnavailable:
      'Δεν έρχεται ήχος από το μικρόφωνο. Ελέγξτε αν είναι συνδεδεμένο.',
  instrument: 'Όργανο',
  tuning: 'Κούρδισμα',
  settings: 'Ρυθμίσεις',
  language: 'Γλώσσα',
  deviceLanguage: 'Γλώσσα συσκευής',
  noteNames: 'Ονόματα νοτών',
  byLanguage: 'Ανάλογα με τη γλώσσα',
  referencePitch: 'Συχνότητα του λα (A4)',
  lower: 'Χαμηλότερα',
  higher: 'Ψηλότερα',
  license:
      'Ελεύθερο λογισμικό (GNU GPL v3). Χωρίς διαφημίσεις, λογαριασμό ή παρακολούθηση.',
  instruments: {
    InstrumentId.chromatic: 'Χρωματικό (κάθε νότα)',
    InstrumentId.guitar: 'Κιθάρα',
    InstrumentId.guitar7: '7χορδη κιθάρα',
    InstrumentId.bass: 'Μπάσο',
    InstrumentId.bass5: '5χορδο μπάσο',
    InstrumentId.ukulele: 'Γιουκαλίλι',
    InstrumentId.baritoneUkulele: 'Βαρύτονο γιουκαλίλι',
    InstrumentId.violin: 'Βιολί',
    InstrumentId.viola: 'Βιόλα',
    InstrumentId.cello: 'Τσέλο',
    InstrumentId.doubleBass: 'Κοντραμπάσο',
    InstrumentId.mandolin: 'Μαντολίνο',
    InstrumentId.banjo: '5χορδο μπάντζο',
  },
  tunings: {
    TuningId.standard: 'Κανονικό',
    TuningId.halfStepDown: 'Ημιτόνιο κάτω',
    TuningId.wholeStepDown: 'Τόνο κάτω',
    TuningId.lowG: 'Χαμηλό σολ',
    TuningId.dTuning: 'Κούρδισμα σε ρε',
    TuningId.solo: 'Σόλο',
  },
);
