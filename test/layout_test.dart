import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tempitch/app.dart';
import 'package:tempitch/ui/instrument_sheet.dart';
import 'package:tempitch/ui/page_body.dart';

import 'fakes.dart';

/// What is in sight on real screens. With the real font: the letters of the
/// default one of the tests are squares, so texts would take more lines.
void main() {
  setUpAll(() async {
    final fonts = '${Platform.environment['FLUTTER_ROOT']}'
        '/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  Future<void> launch(WidgetTester tester, Size size) async {
    addTearDown(tester.view.reset);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    final fakes = await Fakes.create({'language': 'fr'});
    await tester.pumpWidget(
      ProviderScope(overrides: fakes.overrides, child: const TemPitchApp()),
    );
    await tester.pumpAndSettle();
  }

  // Between the bars of the browser: iPhone 18 Pro (its buttons were cut), a
  // smaller iPhone, Pixel 8a, a phone on its side.
  for (final size in const [
    Size(402, 691),
    Size(375, 629),
    Size(411, 731),
    Size(740, 300),
  ]) {
    testWidgets('the main buttons are in sight at $size', (tester) async {
      await launch(tester, size);
      for (final (tool, buttons) in [
        ('tool-tuner', ['start', 'tone']),
        ('tool-chords', ['chord-play']),
        ('tool-tuningFork', ['fork-play']),
        ('tool-metronome', ['metronome-play', 'tap']),
      ]) {
        await tester.tap(find.byKey(Key(tool)));
        await tester.pumpAndSettle();
        final page = tester.getRect(find.byType(PageFrame));
        for (final button in buttons) {
          final rect = tester.getRect(find.byKey(Key(button)));
          expect(page.expandToInclude(rect), page, reason: button);
          expect(find.byKey(Key(button)).hitTestable(), findsOneWidget);
        }
      }
    });

    if (size.height < 600) continue;
    testWidgets('nothing to scroll to tune at $size', (tester) async {
      await launch(tester, size);
      final scroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(PageFrame),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scroll.position.maxScrollExtent, 0);
    });
  }

  testWidgets('the instrument is on the left on every platform',
      (tester) async {
    await launch(tester, const Size(402, 691));
    expect(tester.getTopLeft(find.byType(InstrumentButton)).dx, lessThan(20));
  }, variant: TargetPlatformVariant.all());
}
