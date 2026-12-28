import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tempitch/app.dart';
import 'package:tempitch/app_info.dart';

import 'fakes.dart';

/// What is shown until Flutter draws the app: the logo, with a spinner on the
/// web page.
void main() {
  final page = File('tool/web/loading.html').readAsStringSync();
  final script = File('tool/bootstrap_platforms.sh').readAsStringSync();

  String css(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  testWidgets('has the colors of the app', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final palettes = RegExp(r':root \{.*\}').allMatches(page).toList();
    expect(palettes, hasLength(2));
    for (final (i, brightness) in [Brightness.light, Brightness.dark].indexed) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      final fakes = await Fakes.create();
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: fakes.overrides,
          child: const TemPitchApp(),
        ),
      );
      await tester.pumpAndSettle();
      final scheme =
          Theme.of(tester.element(find.byType(Scaffold).first)).colorScheme;
      final palette = palettes[i][0]!;
      expect(palette, contains('--surface: ${css(scheme.surface)};'));
      expect(palette, contains('--primary: ${css(scheme.primary)};'));
      expect(
        palette,
        contains('--track: ${css(scheme.surfaceContainerHighest)};'),
      );
      // Android and iOS: once for all versions, once for Android 12.
      final key = brightness == Brightness.dark ? 'color_dark' : 'color';
      final colors = RegExp('^ +$key: "(.*)"', multiLine: true)
          .allMatches(script)
          .map((match) => match[1]!.toLowerCase());
      expect(colors, [css(scheme.surface), css(scheme.surface)]);
    }
  });

  test('goes away with the first frame of the app', () {
    expect(page, contains("addEventListener('flutter-first-frame'"));
    expect(page, contains('loading.remove()'));
  });

  test('shows the logo', () {
    // Made by flutter_launcher_icons.
    expect(page, contains('<img src="icons/Icon-192.png" alt="">'));
    final images = RegExp(r'^ +image(?:_path)?: (assets/\S+)', multiLine: true)
        .allMatches(script)
        .map((match) => match[1]!)
        .toSet();
    expect(images, contains('assets/icon/splash.png'));
    for (final image in images) {
      expect(File(image).existsSync(), isTrue, reason: image);
    }
  });

  test('has the name of the app for screen readers', () {
    expect(page, contains('role="progressbar" aria-label="$appName"'));
  });

  test('is put in the page by the bootstrap script', () {
    expect(script, contains('tool/web/loading.html'));
    // The script finds the previous version between these two lines.
    expect(page, startsWith('  <!-- loading: start'));
    expect(page, endsWith('<!-- loading: end -->\n'));
  });
}
