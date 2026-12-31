import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tempitch/app.dart';
import 'package:tempitch/app_info.dart';
import 'package:tempitch/audio/pitch_smoother.dart';
import 'package:tempitch/audio/microphone.dart';
import 'package:tempitch/l10n/app_strings.dart';
import 'package:tempitch/ui/metronome_page.dart';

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

  Future<void> tap(
    WidgetTester tester,
    String key, {
    bool settle = true,
  }) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    settle ? await tester.pumpAndSettle() : await tester.pump();
  }

  /// A tap while the metronome plays: its dots never settle.
  Future<void> press(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pump();
    await tester.tap(find.byKey(Key(key)));
    await tester.pump(const Duration(milliseconds: 500));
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
        ? widget.data ?? widget.textSpan!.toPlainText()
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
    expect(fakes.player.playing, closeTo(146.832, 0.05));
    await tap(tester, 'string-5');
    expect(fakes.player.playing, closeTo(329.628, 0.05));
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

    final slider = find.byKey(const Key('needle-speed'));
    expect(tester.widget<Slider>(slider).value, NeedleSpeed.standard.step);
    await tester.drag(slider, const Offset(1000, 0));
    await tester.pumpAndSettle();
    expect(fakes.prefs.getInt('needle_speed'), NeedleSpeed.max);
    await tester.drag(slider, const Offset(-1000, 0));
    await tester.pumpAndSettle();
    expect(fakes.prefs.getInt('needle_speed'), 0);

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

  testWidgets('the About dialog tells which build runs', (tester) async {
    await launch(tester);
    await tap(tester, 'settings');
    await tap(tester, 'about');
    expect(
      find.descendant(
        of: find.byType(AboutDialog),
        matching: find.text('Version: ${versionLabel()}'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('releases the microphone in the background', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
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

    // A phone stops the metronome, a computer lets it play.
    await tap(tester, 'tool-metronome');
    for (final (platform, plays) in [
      (TargetPlatform.android, false),
      (TargetPlatform.windows, true),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      await press(tester, 'metronome-play');
      go(AppLifecycleState.inactive);
      go(AppLifecycleState.hidden);
      expect(fakes.metronomePlayer.wav != null, plays);
      go(AppLifecycleState.inactive);
      go(AppLifecycleState.resumed);
    }
    await press(tester, 'metronome-play');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('only the tool on screen makes or hears sound', (tester) async {
    await launch(tester);
    await tap(tester, 'start');
    await tap(tester, 'tool-tuningFork');
    expect(fakes.microphone.running, isFalse);
    await tap(tester, 'fork-play');
    expect(fakes.player.playing, closeTo(440, 0.05));
    await tap(tester, 'tool-metronome');
    expect(fakes.player.wav, isNull);
    await press(tester, 'metronome-play');
    expect(fakes.metronomePlayer.wav, isNotNull);
    await press(tester, 'tool-tuner');
    await tester.pumpAndSettle();
    expect(fakes.metronomePlayer.wav, isNull);
    // It was listening before: it listens again.
    expect(fakes.microphone.listening, isTrue);
  });

  testWidgets('chords and favorites', (tester) async {
    await launch(tester);
    await tap(tester, 'tool-chords');
    expect(textOf(tester, 'chord-name'), 'C');
    expect(textOf(tester, 'chord-notes'), 'C · E · G');
    expect(find.bySemanticsLabel('x 3 2 0 1 0'), findsOneWidget);

    await tap(tester, 'favorites');
    expect(find.text(en.noFavorite), findsOneWidget);
    await tap(tester, 'favorites');

    await tap(tester, 'root-9');
    await tap(tester, 'type-minor');
    expect(textOf(tester, 'chord-name'), 'Am');
    await tap(tester, 'position-next');
    expect(textOf(tester, 'position'), startsWith('2 / '));
    expect(find.byTooltip(en.addFavorite), findsOneWidget);
    await tap(tester, 'favorite');
    expect(find.byTooltip(en.removeFavorite), findsOneWidget);
    await tap(tester, 'root-2');
    expect(find.byTooltip(en.addFavorite), findsOneWidget);

    await tap(tester, 'favorites');
    expect(find.bySemanticsLabel(RegExp('x 0 2 2 1 0')), findsOneWidget);
    // The same favorites on another instrument, with its own shapes.
    await tap(tester, 'instrument');
    expect(find.byKey(const Key('instrument-violin')), findsNothing);
    await scrollTo(tester, 'instrument-ukulele');
    await tap(tester, 'instrument-ukulele');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('2 0 0 0')), findsOneWidget);
    await tap(tester, 'favorite-9:minor');
    expect(textOf(tester, 'chord-name'), 'Am');
    await tap(tester, 'favorite');
    await tap(tester, 'favorites');
    expect(find.text(en.noFavorite), findsOneWidget);
  });

  testWidgets('plays a chord, until another tool is chosen', (tester) async {
    await launch(tester);
    await tap(tester, 'tool-chords');
    await tap(tester, 'chord-play');
    expect(fakes.player.wav, isNotNull);
    expect(fakes.player.looping, isFalse);
    await tap(tester, 'tool-tuner');
    expect(fakes.player.wav, isNull);

    await tap(tester, 'tool-chords');
    fakes.player.error = StateError('no output');
    await tap(tester, 'chord-play');
    expect(find.text(en.toneFailed), findsOneWidget);
  });

  testWidgets('tuning fork', (tester) async {
    await launch(tester);
    await tap(tester, 'tool-tuningFork');
    expect(textOf(tester, 'fork-note'), 'A4');
    expect(textOf(tester, 'fork-frequency'), '440.0 Hz');
    await tap(tester, 'fork-play');
    await tap(tester, 'fork-4');
    expect(textOf(tester, 'fork-note'), 'E4');
    expect(fakes.player.playing, closeTo(329.63, 0.05));
    await tap(tester, 'octave-higher');
    expect(textOf(tester, 'fork-note'), 'E5');
    await tap(tester, 'a4-higher');
    expect(textOf(tester, 'fork-frequency'), '660.8 Hz');
    expect(fakes.player.playing, closeTo(660.75, 0.05));
    await tap(tester, 'fork-play');
    expect(fakes.player.wav, isNull);
  });

  testWidgets('metronome', (tester) async {
    await launch(tester);
    await tap(tester, 'tool-metronome');
    expect(textOf(tester, 'tempo'), '100');
    expect(textOf(tester, 'marking'), 'BPM · Andante');
    await tap(tester, 'tempo-higher');
    expect(textOf(tester, 'tempo'), '101');
    await tap(tester, 'tempo-lower');
    await tap(tester, 'beats-lower');
    expect(textOf(tester, 'beats'), '3');
    expect(find.byKey(const Key('beat-3')), findsNothing);

    fakes.awake.clear();
    await press(tester, 'metronome-play');
    expect(fakes.awake, [true]);
    // The lit dot follows the sound.
    for (final (position, dot) in [(0, 0), (700, 1), (1300, 2), (1900, 0)]) {
      fakes.metronomePlayer.position = Duration(milliseconds: position);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pump();
      expect(find.byKey(Key('beat-$dot-on')), findsOneWidget);
    }
    await press(tester, 'metronome-play');
    expect(fakes.awake, [true, false]);
    expect(find.byKey(const Key('beat-0-on')), findsNothing);

    await tester.drag(find.byKey(const Key('tempo-slider')), const Offset(900, 0));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'tempo'), '300');
  });

  testWidgets('taps set the tempo', (tester) async {
    var now = Duration.zero;
    fakes = await Fakes.create();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakes.overrides,
          tapClockProvider.overrideWithValue(() => now),
        ],
        child: const TemPitchApp(),
      ),
    );
    await tap(tester, 'tool-metronome');
    for (var i = 0; i < 4; i++) {
      await tap(tester, 'tap');
      now += const Duration(milliseconds: 500);
    }
    expect(textOf(tester, 'tempo'), '120');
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
        await launch(tester, {
          'language': tag,
          'instrument': 'guitar7',
          'chord': '8:minorMajorSeventh',
        });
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
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        await tap(tester, 'tool-chords');
        await tap(tester, 'favorites');
        await tap(tester, 'favorites');
        await tap(tester, 'favorite');
        await tap(tester, 'favorites');
        await tap(tester, 'tool-tuningFork');
        await tap(tester, 'fork-play');
        await tap(tester, 'tool-metronome');
        await tap(tester, 'metronome-play', settle: false);
        await tester.pump(const Duration(milliseconds: 300));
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
      for (final tool in ['tool-chords', 'tool-tuningFork', 'tool-metronome']) {
        await tap(tester, tool);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      }
      await tap(tester, 'tool-chords');
      await tap(tester, 'favorite');
      await tap(tester, 'favorites');
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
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
