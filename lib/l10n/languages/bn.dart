import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const bn = Translation(
  languageName: 'বাংলা',
  naming: NoteNaming.english,
  start: 'টিউনিং শুরু করুন',
  stop: 'থামান',
  playString: 'একটি তার বাজান',
  playNote: 'একটি সুর বাজান',
  microphoneUse:
      'মাইক্রোফোন শুধু সুর চিনতে ব্যবহৃত হয়। কিছুই রেকর্ড বা পাঠানো হয় না।',
  inTune: 'সুরে আছে',
  tooLow: 'খুব নিচু: টান দিন',
  tooHigh: 'খুব উঁচু: ঢিলা করুন',
  allTuned: 'সব তার সুরে আছে',
  auto: 'অটো',
  autoHint: 'বাজানো তারটি চিনুন',
  referenceTone: 'নির্দেশক সুর',
  stopTone: 'সুর থামান',
  toneFailed: 'সুরটি বাজানো যাচ্ছে না। অডিও আউটপুট দেখুন।',
  microphoneDenied:
      'ডিভাইস বা ব্রাউজারের সেটিংসে মাইক্রোফোনের অনুমতি দিয়ে আবার চেষ্টা করুন।',
  microphoneUnavailable:
      'মাইক্রোফোন থেকে কোনো শব্দ আসছে না। এটি সংযুক্ত কি না দেখুন।',
  instrument: 'বাদ্যযন্ত্র',
  tuning: 'টিউনিং',
  settings: 'সেটিংস',
  language: 'ভাষা',
  deviceLanguage: 'ডিভাইসের ভাষা',
  noteNames: 'সুরের নাম',
  byLanguage: 'ভাষা অনুযায়ী',
  referencePitch: 'A4-এর কম্পাঙ্ক',
  lower: 'কমান',
  higher: 'বাড়ান',
  license:
      'মুক্ত সফটওয়্যার (GNU GPL v3)। বিজ্ঞাপন, অ্যাকাউন্ট বা ট্র্যাকার নেই।',
  instruments: {
    InstrumentId.chromatic: 'ক্রোমাটিক (যেকোনো সুর)',
    InstrumentId.guitar: 'গিটার',
    InstrumentId.guitar7: '৭ তারের গিটার',
    InstrumentId.bass: 'বেস গিটার',
    InstrumentId.bass5: '৫ তারের বেস গিটার',
    InstrumentId.ukulele: 'ইউকুলেলে',
    InstrumentId.baritoneUkulele: 'ব্যারিটোন ইউকুলেলে',
    InstrumentId.violin: 'বেহালা',
    InstrumentId.viola: 'ভিয়োলা',
    InstrumentId.cello: 'চেলো',
    InstrumentId.doubleBass: 'ডাবল বেস',
    InstrumentId.mandolin: 'ম্যান্ডোলিন',
    InstrumentId.banjo: '৫ তারের ব্যাঞ্জো',
  },
  tunings: {
    TuningId.standard: 'স্ট্যান্ডার্ড',
    TuningId.halfStepDown: 'আধা সুর নিচে',
    TuningId.wholeStepDown: 'এক সুর নিচে',
    TuningId.lowG: 'লো G',
    TuningId.dTuning: 'D টিউনিং',
    TuningId.solo: 'সোলো',
  },
);
