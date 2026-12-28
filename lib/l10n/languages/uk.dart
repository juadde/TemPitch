import '../../music/instruments.dart';
import '../../music/note.dart';
import '../translation.dart';

const uk = Translation(
  languageName: 'Українська',
  naming: NoteNaming.english,
  solfege: 'До Ре Мі Фа Соль Ля Сі',
  start: 'Почати налаштування',
  stop: 'Зупинити',
  playString: 'Зіграйте на струні',
  playNote: 'Зіграйте ноту',
  microphoneUse:
      'Мікрофон потрібен лише для розпізнавання ноти. Нічого не записується й не надсилається.',
  inTune: 'Налаштовано',
  tooLow: 'Занизько: підтягніть',
  tooHigh: 'Зависоко: послабте',
  allTuned: 'Усі струни налаштовано',
  auto: 'Авто',
  autoHint: 'Розпізнавати струну, на якій грають',
  referenceTone: 'Еталонна нота',
  stopTone: 'Зупинити ноту',
  toneFailed: 'Не вдається відтворити ноту. Перевірте аудіовихід.',
  microphoneDenied:
      'Дозвольте мікрофон у налаштуваннях пристрою чи браузера та спробуйте ще раз.',
  microphoneUnavailable:
      'Немає звуку з мікрофона. Перевірте, чи його під’єднано.',
  instrument: 'Інструмент',
  tuning: 'Стрій',
  settings: 'Налаштування',
  language: 'Мова',
  deviceLanguage: 'Мова пристрою',
  noteNames: 'Назви нот',
  byLanguage: 'Відповідно до мови',
  referencePitch: 'Частота ля (A4)',
  lower: 'Нижче',
  higher: 'Вище',
  license:
      'Вільне програмне забезпечення (GNU GPL v3). Без реклами, облікового запису й стеження.',
  instruments: {
    InstrumentId.chromatic: 'Хроматичний (будь-яка нота)',
    InstrumentId.guitar: 'Гітара',
    InstrumentId.guitar7: '7-струнна гітара',
    InstrumentId.bass: 'Бас-гітара',
    InstrumentId.bass5: '5-струнна бас-гітара',
    InstrumentId.ukulele: 'Укулеле',
    InstrumentId.baritoneUkulele: 'Баритон-укулеле',
    InstrumentId.violin: 'Скрипка',
    InstrumentId.viola: 'Альт',
    InstrumentId.cello: 'Віолончель',
    InstrumentId.doubleBass: 'Контрабас',
    InstrumentId.mandolin: 'Мандоліна',
    InstrumentId.banjo: '5-струнне банджо',
  },
  tunings: {
    TuningId.standard: 'Стандартний',
    TuningId.halfStepDown: 'На півтону нижче',
    TuningId.wholeStepDown: 'На тон нижче',
    TuningId.lowG: 'Низьке соль',
    TuningId.dTuning: 'Стрій ре',
    TuningId.solo: 'Сольний',
  },
);
