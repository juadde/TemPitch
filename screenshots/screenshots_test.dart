// Images of the store listing, rendered by a widget test with the real fonts
// and a simulated instrument: `make store-images`.
//
// Writes, per listing language, 5 phone screenshots (1080 x 1920) and the
// feature graphic (1024 x 500) into fastlane/metadata/android/<locale>/images/.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tempitch/app.dart';
import 'package:tempitch/l10n/app_strings.dart';

import '../test/fakes.dart';

/// Language of the app, by Google Play listing language.
const locales = {'en-US': 'en', 'fr-FR': 'fr'};

String images(String locale) =>
    '../fastlane/metadata/android/$locale/images';

/// Fonts of the Flutter SDK, and one with ♯ and ♭, which they lack.
final material = '${Platform.environment['FLUTTER_ROOT']}'
    '/bin/cache/artifacts/material_fonts';
final signs = Platform.environment['SIGNS_FONT'] ??
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';

Future<void> loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    final bytes = File(file).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await loadFont('Roboto', [
      '$material/Roboto-Regular.ttf',
      '$material/Roboto-Medium.ttf',
      '$material/Roboto-Bold.ttf',
    ]);
    await loadFont('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
    await loadFont('Signs', [signs]);
  });

  for (final MapEntry(key: locale, value: language) in locales.entries) {
    testWidgets('screenshots $locale', (tester) async {
      tester.view
        ..physicalSize = const Size(1080, 1920)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      late Fakes fakes;
      Future<void> launch(Map<String, Object> prefs) async {
        fakes = await Fakes.create({'language': language, ...prefs});
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: fakes.overrides,
            child: const TemPitchApp(fontFamilyFallback: ['Signs']),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> tap(String key) async {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
      }

      Future<void> listenTo(List<double> strings) async {
        await tap('start');
        for (final frequency in strings) {
          fakes.microphone.pluckString(frequency);
          await tester.pumpAndSettle();
        }
      }

      Future<void> shoot(String name) => expectLater(
            find.byType(TemPitchApp),
            matchesGoldenFile('${images(locale)}/phoneScreenshots/$name.png'),
          );

      debugDisableShadows = false;
      try {
        await launch({});
        await listenTo([82.41, 110]);
        await shoot('1_tuner');

        await launch({
          'chord': '9:minor',
          'favorite_chords': ['9:minor'],
        });
        await tap('tool-chords');
        await shoot('2_chords');

        await launch({});
        await tap('tool-metronome');
        await shoot('3_metronome');

        await tap('tool-tuningFork');
        await shoot('4_tuning_fork');

        tester.platformDispatcher.platformBrightnessTestValue =
            Brightness.dark;
        await launch({'instrument': 'ukulele'});
        await listenTo([392, 255]);
        await shoot('5_dark');
      } finally {
        debugDisableShadows = true;
      }
    });

    testWidgets('feature graphic $locale', (tester) async {
      tester.view
        ..physicalSize = const Size(1024, 500)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final text = AppStrings.forTag(language).text;
      final logo =
          MemoryImage(File('assets/icon/splash.png').readAsBytesSync());
      const teal = Color(0xFF00696D);
      const pale = Color(0xFF9CE0DF);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ColoredBox(
            color: teal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image(image: logo, width: 330),
                const SizedBox(width: 48),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TemPitch',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 92,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final line in [
                      '${text.tuner} · ${text.chords}',
                      '${text.tuningFork} · ${text.metronome}',
                    ])
                      Text(
                        line,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 38,
                          height: 1.35,
                          color: pale,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => precacheImage(logo, tester.element(find.byType(Image))),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(ColoredBox).first,
        matchesGoldenFile('${images(locale)}/featureGraphic.png'),
      );
    });
  }
}
