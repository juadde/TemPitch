import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tempitch/app.dart';
import 'package:tempitch/audio/microphone.dart';
import 'package:tempitch/l10n/app_strings.dart';

import 'fakes.dart';

void main() {
  late Fakes fakes;
  final en = AppStrings.forTag('en').text;

  Future<void> launch(
    WidgetTester tester, [
    Map<String, Object> prefs = const {},
  ]) async {
    fakes = await Fakes.create(prefs);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: fakes.overrides,
        child: const TemPitchApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, String key) =>
      tester.dragUntilVisible(
        find.byKey(Key(key)),
        find.byType(ListView),
        const Offset(0, -100),
      );

  String textOf(WidgetTester tester, String key) {
    final found = find.byKey(Key(key));
    final text = tester.widget(found) is Text
        ? found
        : find.descendant(of: found, matching: find.byType(RichText));
    final widget = tester.widget(text);
    return widget is Text
        ? widget.data!
        : (widget as RichText).text.toPlainText();
  }

  testWidgets('tunes a string', (tester) async {
    await launch(tester);
    expect(find.text(en.microphoneUse), findsOneWidget);
    await tap(tester, 'start');
    expect(find.text(en.playString), findsOneWidget);
    expect(fakes.awake, [true]);

    fakes.microphone.pluckString(107);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'note'), 'A2');
    expect(find.text(en.tooLow), findsOneWidget);
    expect(textOf(tester, 'measure'), '−48 cents · 107.0 Hz');

    fakes.microphone.pluckString(113);
    await tester.pumpAndSettle();
    expect(find.text(en.tooHigh), findsOneWidget);

    fakes.microphone.pluckString(110);
    await tester.pumpAndSettle();
    expect(find.text(en.inTune), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('string-1')),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );

    await tap(tester, 'stop');
    expect(fakes.awake, [true, false]);
    expect(fakes.microphone.listening, isFalse);
  });

  testWidgets('says when all the strings are done', (tester) async {
    await launch(tester, {'instrument': 'violin'});
    await tap(tester, 'start');
    for (final f in [195.998, 293.665, 440.0, 659.255]) {
      fakes.microphone.pluckString(f);
      await tester.pumpAndSettle();
    }
    fakes.microphone.silence();
    await tester.pumpAndSettle();
    expect(find.text(en.allTuned), findsOneWidget);
  });

  testWidgets('explains a refused microphone', (tester) async {
    await launch(tester);
    fakes.microphone.error =
        const MicrophoneException(MicrophoneProblem.permissionDenied);
    await tap(tester, 'start');
    expect(find.text(en.microphoneDenied), findsOneWidget);
    expect(find.byKey(const Key('start')), findsOneWidget);
  });

  testWidgets('chooses an instrument and a tuning', (tester) async {
    await launch(tester);
    await tap(tester, 'instrument');
    await scrollTo(tester, 'instrument-ukulele');
    await tap(tester, 'instrument-ukulele');
    // Several tunings: the sheet stays open to choose one.
    await tap(tester, 'tuning-lowG');
    expect(find.byKey(const Key('tuning-lowG')), findsNothing);
    expect(find.text('Ukulele'), findsOneWidget);
    expect(find.text('Low G'), findsOneWidget);
    expect(find.byKey(const Key('string-3')), findsOneWidget);
    expect(find.byKey(const Key('string-4')), findsNothing);

    await tap(tester, 'instrument');
    await scrollTo(tester, 'instrument-violin');
    await tap(tester, 'instrument-violin');
    expect(find.text('Violin'), findsOneWidget);
  });

  testWidgets('chooses a string and plays it', (tester) async {
    await launch(tester);
    await tap(tester, 'string-2');
    expect(textOf(tester, 'note'), 'D3');
    await tap(tester, 'tone');
    expect(fakes.player.playing, closeTo(146.832, 0.001));
    await tap(tester, 'string-5');
    expect(fakes.player.playing, closeTo(329.628, 0.001));
    await tap(tester, 'tone');
    expect(fakes.player.playing, isNull);
    await tap(tester, 'string-5');
    expect(textOf(tester, 'note'), '–');
  });

  testWidgets('says when the note cannot be played', (tester) async {
    await launch(tester);
    fakes.player.error = StateError('no output');
    await tap(tester, 'tone');
    expect(find.text(en.toneFailed), findsOneWidget);
  });

  testWidgets('settings', (tester) async {
    await launch(tester);
    await tap(tester, 'settings');
    await tap(tester, 'a4-higher');
    expect(textOf(tester, 'a4'), '441 Hz');
    await tap(tester, 'a4-reset');
    expect(textOf(tester, 'a4'), '440 Hz');

    await tap(tester, 'naming');
    await tester.tap(find.text('Do Re Mi Fa Sol La Si').last);
    await tester.pumpAndSettle();
    expect(find.text('Mi'), findsNWidgets(2));

    await tap(tester, 'language');
    await tester.tap(find.text('Français').last);
    await tester.pumpAndSettle();
    expect(find.text('Réglages'), findsOneWidget);
    expect(find.text('Guitare'), findsOneWidget);
    // The syllables too are those of the language.
    expect(find.text('Ré'), findsOneWidget);
  });

  testWidgets('releases the microphone in the background', (tester) async {
    await launch(tester);
    await tap(tester, 'start');
    void go(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.hidden);
    await tester.pumpAndSettle();
    expect(fakes.microphone.listening, isFalse);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(fakes.microphone.listening, isTrue);
  });

  // Every language on a small phone, a phone on its side and a desktop
  // window, with large text: an overflow fails the test.
  for (final tag in AppStrings.translations.keys) {
    testWidgets('fits the screen in $tag', (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      tester.view.devicePixelRatio = 1;
      for (final (size, scale) in const [
        (Size(320, 568), 1.0),
        (Size(360, 640), 1.5),
        (Size(640, 360), 1.0),
        (Size(1280, 800), 1.0),
      ]) {
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await launch(tester, {'language': tag, 'instrument': 'guitar7'});
        fakes.microphone.error =
            const MicrophoneException(MicrophoneProblem.permissionDenied);
        await tap(tester, 'start');
        fakes.microphone.error = null;
        await tap(tester, 'start');
        fakes.microphone.pluckString(107);
        await tester.pumpAndSettle();
        await tap(tester, 'settings');
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        await tap(tester, 'instrument');
      }
    });
  }

  testWidgets('meets the accessibility guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await launch(tester);
      await tap(tester, 'start');
      fakes.microphone.pluckString(110);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      expect(find.bySemanticsLabel('A 2, In tune'), findsOneWidget);
    }
    tester.platformDispatcher.clearAllTestValues();
    semantics.dispose();
  });

  testWidgets('vibrates when a string is done', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    await launch(tester);
    await tap(tester, 'start');
    fakes.microphone.pluckString(110);
    await tester.pumpAndSettle();
    expect(calls, contains('HapticFeedback.vibrate'));
  });
}
