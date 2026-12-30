import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:tempitch/audio/pitch_smoother.dart';
import 'package:tempitch/l10n/app_strings.dart';
import 'package:tempitch/music/instruments.dart';
import 'package:tempitch/music/note.dart';
import 'package:tempitch/state/settings.dart';

import 'fakes.dart';

void main() {
  /// A new start of the app, with what the previous one saved.
  Future<ProviderContainer> launch([Map<String, Object>? prefs]) async {
    final fakes = prefs == null ? null : await Fakes.create(prefs);
    if (fakes != null) saved = fakes;
    return ProviderContainer.test(overrides: saved.overrides);
  }

  test('everything is remembered', () async {
    var app = await launch({});
    app.read(languageProvider.notifier).set(AppStrings.localeOf('zh_Hant'));
    app.read(noteNamingProvider.notifier).set(NoteNaming.german);
    app.read(needleSpeedProvider.notifier).set(const NeedleSpeed(9));
    app.read(a4Provider.notifier).set(442);
    final selection = app.read(selectionProvider.notifier);
    final guitar = Instrument.byName('guitar');
    selection.setTuning(guitar.tuning(TuningId.dropD)!);
    selection.setInstrument(Instrument.byName('ukulele'));

    app = await launch();
    expect(AppStrings.tagFor(app.read(languageProvider)!), 'zh_Hant');
    expect(app.read(noteNamingProvider), NoteNaming.german);
    expect(app.read(needleSpeedProvider), const NeedleSpeed(9));
    expect(app.read(a4Provider), 442);
    expect(app.read(selectionProvider).instrument.id, InstrumentId.ukulele);
    // Each instrument keeps its own tuning.
    app.read(selectionProvider.notifier).setInstrument(guitar);
    expect(app.read(selectionProvider).tuning!.id, TuningId.dropD);

    app.read(languageProvider.notifier).set(null);
    app.read(noteNamingProvider.notifier).set(null);
    app = await launch();
    expect(app.read(languageProvider), isNull);
    expect(app.read(noteNamingProvider), isNull);
  });

  test('unknown saved values are ignored', () async {
    final app = await launch(
      {
        'language': 'xx',
        'note_naming': '?',
        'needle_speed': '?',
        'a4': 9000,
        'instrument': 'kazoo',
      },
    );
    expect(app.read(languageProvider), isNull);
    expect(app.read(noteNamingProvider), isNull);
    expect(app.read(needleSpeedProvider), NeedleSpeed.standard);
    expect(app.read(a4Provider), A4Controller.max);
    expect(app.read(selectionProvider).instrument.id, InstrumentId.guitar);
  });

  test('the needle speed of the older versions is kept', () async {
    for (final (saved, step) in [
      ('slow', 1),
      ('normal', NeedleSpeed.standard.step),
      ('fast', 8),
      (99, NeedleSpeed.max),
      (-1, 0),
    ]) {
      final app = await launch({'needle_speed': saved});
      expect(app.read(needleSpeedProvider).step, step, reason: '$saved');
    }
  });

  group('languages', () {
    test('each has every name and is known to Flutter', () {
      final english = AppStrings.forTag('en').text;
      for (final MapEntry(key: tag, value: text)
          in AppStrings.translations.entries) {
        final strings = AppStrings.forTag(tag);
        for (final id in InstrumentId.values) {
          expect(strings.instrumentName(id), isNotEmpty, reason: '$tag $id');
        }
        for (final id in TuningId.values) {
          expect(strings.tuningName(id), isNotEmpty, reason: '$tag $id');
        }
        expect(text.solfege.split(' '), hasLength(7), reason: tag);
        if (tag != 'en') {
          expect(text.microphoneUse, isNot(english.microphoneUse), reason: tag);
        }
        final locale = AppStrings.localeOf(tag);
        expect(AppStrings.tagFor(locale), tag);
        for (final delegate in GlobalMaterialLocalizations.delegates) {
          expect(delegate.isSupported(locale), isTrue, reason: tag);
        }
      }
      final names = AppStrings.translations.values.map((t) => t.languageName);
      expect(names.toSet(), hasLength(names.length));
    });

    test('the first device language with a translation is used', () {
      String resolve(List<Locale> locales) =>
          AppStrings.tagFor(AppStrings.resolve(locales))!;
      expect(resolve([]), 'en');
      expect(resolve([const Locale('fr', 'CA')]), 'fr');
      expect(resolve([const Locale('tlh'), const Locale('it')]), 'it');
      expect(resolve([const Locale('nn', 'NO')]), 'nb');
      expect(resolve([const Locale('zh', 'CN')]), 'zh');
      expect(resolve([const Locale('zh', 'TW')]), 'zh_Hant');
      expect(
        resolve([
          const Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hans',
            countryCode: 'HK',
          ),
        ]),
        'zh',
      );
    });

    test('notes follow the language unless chosen', () {
      final b3 = Note.parse('B3');
      expect(AppStrings.forTag('en').noteName(b3, null), 'B');
      expect(AppStrings.forTag('fr').noteName(b3, null), 'Si');
      expect(AppStrings.forTag('de').noteName(b3, null), 'H');
      expect(AppStrings.forTag('de').noteName(b3, NoteNaming.english), 'B');
      expect(
        AppStrings.forTag('fr').noteName(Note.parse('D3'), null),
        'Ré',
      );
    });
  });
}

late Fakes saved;
