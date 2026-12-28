import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/widgets.dart';

import '../music/chords.dart';
import '../music/instruments.dart';
import '../music/note.dart';
import 'languages/ar.dart';
import 'languages/bg.dart';
import 'languages/bn.dart';
import 'languages/ca.dart';
import 'languages/cs.dart';
import 'languages/da.dart';
import 'languages/de.dart';
import 'languages/el.dart';
import 'languages/en.dart';
import 'languages/es.dart';
import 'languages/et.dart';
import 'languages/eu.dart';
import 'languages/fa.dart';
import 'languages/fi.dart';
import 'languages/fr.dart';
import 'languages/gl.dart';
import 'languages/he.dart';
import 'languages/hi.dart';
import 'languages/hr.dart';
import 'languages/hu.dart';
import 'languages/id.dart';
import 'languages/is.dart';
import 'languages/it.dart';
import 'languages/ja.dart';
import 'languages/ko.dart';
import 'languages/lt.dart';
import 'languages/lv.dart';
import 'languages/ms.dart';
import 'languages/nb.dart';
import 'languages/nl.dart';
import 'languages/pl.dart';
import 'languages/pt.dart';
import 'languages/ro.dart';
import 'languages/ru.dart';
import 'languages/sk.dart';
import 'languages/sl.dart';
import 'languages/sr.dart';
import 'languages/sv.dart';
import 'languages/th.dart';
import 'languages/tr.dart';
import 'languages/uk.dart';
import 'languages/vi.dart';
import 'languages/zh.dart';
import 'languages/zh_hant.dart';
import 'translation.dart';

/// The texts of the app in the current language. One file per language in
/// languages/; to add one, write its file and list it here.
class AppStrings {
  const AppStrings(this.tag, this.text);

  AppStrings.forTag(String tag) : this(tag, translations[tag]!);

  /// Key in [translations].
  final String tag;
  final Translation text;

  /// By language code, with the script when a language has several.
  static const translations = <String, Translation>{
    'en': en,
    'fr': fr,
    'de': de,
    'es': es,
    'it': it,
    'pt': pt,
    'nl': nl,
    'ca': ca,
    'gl': gl,
    'eu': eu,
    'pl': pl,
    'cs': cs,
    'sk': sk,
    'hu': hu,
    'sl': sl,
    'hr': hr,
    'sr': sr,
    'bg': bg,
    'ro': ro,
    'el': el,
    'tr': tr,
    'lt': lt,
    'lv': lv,
    'et': et,
    'fi': fi,
    'sv': sv,
    'da': da,
    'nb': nb,
    'is': icelandic,
    'uk': uk,
    'ru': ru,
    'ar': ar,
    'he': he,
    'fa': fa,
    'hi': hi,
    'bn': bn,
    'id': id,
    'ms': ms,
    'vi': vi,
    'th': th,
    'zh': zh,
    'zh_Hant': zhHant,
    'ja': ja,
    'ko': ko,
  };

  static final supportedLocales = [
    for (final tag in translations.keys) localeOf(tag),
  ];

  static Locale localeOf(String tag) {
    final parts = tag.split('_');
    return Locale.fromSubtags(
      languageCode: parts.first,
      scriptCode: parts.length > 1 ? parts.last : null,
    );
  }

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings)!;

  /// The translation for a device language, or null.
  static String? tagFor(Locale locale) {
    final code = switch (locale.languageCode) {
      // Both written forms of Norwegian read the same translation.
      'no' || 'nn' => 'nb',
      final code => code,
    };
    if (code == 'zh') {
      final traditional = locale.scriptCode == 'Hant' ||
          locale.scriptCode == null &&
              const {'TW', 'HK', 'MO'}.contains(locale.countryCode);
      return traditional ? 'zh_Hant' : 'zh';
    }
    return translations.containsKey(code) ? code : null;
  }

  /// Picks the first device language that has a translation, else English.
  static Locale resolve(List<Locale>? deviceLocales) {
    for (final device in deviceLocales ?? const <Locale>[]) {
      final tag = tagFor(device);
      if (tag != null) return localeOf(tag);
    }
    return const Locale('en');
  }

  String instrumentName(InstrumentId id) => text.instruments[id]!;

  String tuningName(TuningId id) => switch (id) {
        TuningId.dropD => 'Drop D',
        TuningId.dropC => 'Drop C',
        TuningId.dadgad => 'DADGAD',
        TuningId.openG => 'Open G',
        TuningId.openD => 'Open D',
        TuningId.openE => 'Open E',
        TuningId.doubleC => 'Double C',
        _ => text.tunings[id]!,
      };

  /// Name of [note] without its octave; [naming] null follows the language.
  String noteName(Note note, NoteNaming? naming) =>
      note.name(naming ?? text.naming, solfege: text.solfege);

  /// "Am7", "Lam7": the root as notes are written, then the symbol.
  String chordName(Chord chord, NoteNaming? naming) =>
      chordNotes(chord, naming).first + chord.type.symbol;

  /// The notes of [chord] from its root up.
  List<String> chordNotes(Chord chord, NoteNaming? naming) =>
      chord.noteNames(naming ?? text.naming, solfege: text.solfege);
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => AppStrings.tagFor(locale) != null;

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture(AppStrings.forTag(AppStrings.tagFor(locale)!));

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}
