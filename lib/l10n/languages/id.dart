import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const id = Translation(
  languageName: 'Bahasa Indonesia',
  naming: NoteNaming.english,
  start: 'Mulai menyetem',
  stop: 'Berhenti',
  playString: 'Petik satu senar',
  playNote: 'Mainkan satu nada',
  microphoneUse:
      'Mikrofon hanya dipakai untuk mengenali nada. Tidak ada yang direkam atau dikirim.',
  inTune: 'Sudah pas',
  tooLow: 'Terlalu rendah: kencangkan',
  tooHigh: 'Terlalu tinggi: kendurkan',
  allTuned: 'Semua senar sudah pas',
  auto: 'Otomatis',
  autoHint: 'Kenali senar yang dipetik',
  referenceTone: 'Nada acuan',
  stopTone: 'Hentikan nada',
  toneFailed: 'Nada tidak dapat diputar. Periksa keluaran suara.',
  microphoneDenied:
      'Izinkan mikrofon di pengaturan perangkat atau browser, lalu coba lagi.',
  microphoneUnavailable:
      'Tidak ada suara dari mikrofon. Pastikan mikrofon tersambung.',
  instrument: 'Alat musik',
  tuning: 'Setelan nada',
  settings: 'Pengaturan',
  language: 'Bahasa',
  deviceLanguage: 'Bahasa perangkat',
  noteNames: 'Nama nada',
  byLanguage: 'Menurut bahasa',
  referencePitch: 'Frekuensi A4',
  lower: 'Turunkan',
  higher: 'Naikkan',
  license:
      'Perangkat lunak bebas (GNU GPL v3). Tanpa iklan, akun, atau pelacak.',
  instruments: {
    InstrumentId.chromatic: 'Kromatik (semua nada)',
    InstrumentId.guitar: 'Gitar',
    InstrumentId.guitar7: 'Gitar 7 senar',
    InstrumentId.bass: 'Bas',
    InstrumentId.bass5: 'Bas 5 senar',
    InstrumentId.ukulele: 'Ukulele',
    InstrumentId.baritoneUkulele: 'Ukulele bariton',
    InstrumentId.violin: 'Biola',
    InstrumentId.viola: 'Viola',
    InstrumentId.cello: 'Selo',
    InstrumentId.doubleBass: 'Kontrabas',
    InstrumentId.mandolin: 'Mandolin',
    InstrumentId.banjo: 'Banjo 5 senar',
  },
  tunings: {
    TuningId.standard: 'Standar',
    TuningId.halfStepDown: 'Turun setengah nada',
    TuningId.wholeStepDown: 'Turun satu nada',
    TuningId.lowG: 'G rendah',
    TuningId.dTuning: 'Setelan D',
    TuningId.solo: 'Solo',
  },
);
