import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tempitch/app.dart';
import 'package:tempitch/app_info.dart';

import 'fakes.dart';

/// The spinner of the web page, shown until Flutter draws the app.
void main() {
  final page = File('tool/web/loading.html').readAsStringSync();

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
    }
  });

  test('goes away with the first frame of the app', () {
    expect(page, contains("addEventListener('flutter-first-frame'"));
    expect(page, contains('loading.remove()'));
  });

  test('has the name of the app for screen readers', () {
    expect(page, contains('role="progressbar" aria-label="$appName"'));
  });

  test('is put in the page by the bootstrap script', () {
    final script = File('tool/bootstrap_platforms.sh').readAsStringSync();
    expect(script, contains('tool/web/loading.html'));
    // The script finds the previous version between these two lines.
    expect(page, startsWith('  <!-- loading: start'));
    expect(page, endsWith('<!-- loading: end -->\n'));
  });
}
