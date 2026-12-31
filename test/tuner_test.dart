import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/audio/microphone.dart';
import 'package:tempitch/audio/pitch_smoother.dart';
import 'package:tempitch/music/instruments.dart';
import 'package:tempitch/music/note.dart';
import 'package:tempitch/state/settings.dart';
import 'package:tempitch/state/tuner.dart';

import 'fakes.dart';
import 'signals.dart';

void main() {
  late Fakes fakes;
  late ProviderContainer container;

  Future<void> setUpWith([Map<String, Object> prefs = const {}]) async {
    fakes = await Fakes.create(prefs);
    container = ProviderContainer.test(overrides: fakes.overrides);
    container.listen(tunerProvider, (_, _) {});
  }

  setUp(setUpWith);

  TunerState state() => container.read(tunerProvider);
  TunerController tuner() => container.read(tunerProvider.notifier);

  test('recognises each string of the guitar', () async {
    await tuner().start();
    final strings = Instrument.byName('guitar').tunings.first.strings;
    for (final (i, note) in strings.indexed) {
      fakes.microphone.pluckString(note.frequency());
      expect(state().reading!.string, i);
      expect(state().reading!.target, note);
      expect(state().reading!.inTune, isTrue);
    }
    expect(state().tuned, {0, 1, 2, 3, 4, 5});
    fakes.microphone.silence();
    expect(state().reading, isNull);
  });

  test('a fading G string does not jump to the E string', () async {
    await tuner().start();
    final targets = <Note>{};
    container.listen(tunerProvider, (_, next) {
      if (next.reading case final reading?) targets.add(reading.target);
    });
    final sound = fadeToOctave(196);
    for (var i = 0; i + 1024 <= sound.length; i += 1024) {
      fakes.microphone.hear(Float64List.sublistView(sound, i, i + 1024));
    }
    expect(targets, {Note.parse('G3')});
  });

  test('says which way to turn', () async {
    await tuner().start();
    fakes.microphone.pluckString(107);
    expect(state().reading!.target, Note.parse('A2'));
    expect(state().reading!.cents, closeTo(-47.9, 1));
    fakes.microphone.pluckString(113);
    expect(state().reading!.cents, closeTo(46.6, 1));
    expect(state().tuned, isEmpty);
  });

  test('the last reading stays long enough to be read', () async {
    await tuner().start();
    fakes.microphone.pluckString(107);
    fakes.microphone.hear(Float64List(testRate));
    expect(state().reading!.held, isTrue);
    expect(state().reading!.cents, closeTo(-47.9, 1));
    expect(state().measure, isNotNull);
    fakes.microphone.silence();
    expect(state().reading, isNull);
    expect(state().measure, isNull);
  });

  test('silence does not make a string tuned', () async {
    await tuner().start();
    // In tune, but not for long enough.
    fakes.microphone.hear(pluck(110, length: 4096 + 6 * 1024));
    expect(state().reading!.inTune, isTrue);
    fakes.microphone.silence();
    expect(state().tuned, isEmpty);
  });

  test('the figures change a few times a second only', () async {
    await tuner().start();
    final figures = <double>{};
    final needle = <double>{};
    container.listen(tunerProvider, (_, state) {
      if (state.measure case final m?) figures.add(m.cents);
      if (state.reading case final r?) needle.add(r.cents);
    });
    final sound = pcm16(pluck(107, length: 2 * testRate, noise: 0.02));
    for (var i = 0; i < sound.length; i += 2048) {
      fakes.microphone.controller!.add(
        Uint8List.sublistView(sound, i, math.min(i + 2048, sound.length)),
      );
    }
    expect(needle.length, greaterThan(3 * figures.length));
    expect(figures.length, inInclusiveRange(4, 8));
  });

  test('the speed of the needle applies while listening', () async {
    double at(double cents) => 110 * math.pow(2, cents / 1200).toDouble();
    Future<double> after(NeedleSpeed speed) async {
      await setUpWith();
      await tuner().start();
      fakes.microphone.pluckString(at(-30));
      container.read(needleSpeedProvider.notifier).set(speed);
      fakes.microphone.hear(pluck(110, length: testRate ~/ 2));
      return state().reading!.cents;
    }

    final slow = await after(const NeedleSpeed(0));
    final fast = await after(const NeedleSpeed(NeedleSpeed.max));
    expect(fast, closeTo(0, 1.5));
    expect(slow, lessThan(-5));
  });

  test('the advice does not flicker at the limit', () async {
    await tuner().start();
    double at(double cents) => 110 * math.pow(2, cents / 1200).toDouble();
    fakes.microphone.pluckString(at(6));
    expect(state().reading!.inTune, isFalse);
    fakes.microphone
      ..pluckString(at(3))
      ..pluckString(at(6));
    expect(state().reading!.inTune, isTrue);
    fakes.microphone.pluckString(at(9));
    expect(state().reading!.inTune, isFalse);
  });

  test('a chosen string is kept, however far the sound is', () async {
    await tuner().start();
    await tuner().selectString(0);
    fakes.microphone.pluckString(110);
    expect(state().reading!.target, Note.parse('E2'));
    expect(state().reading!.cents, closeTo(500, 1));
    await tuner().selectString(null);
    fakes.microphone.pluckString(110);
    expect(state().reading!.target, Note.parse('A2'));
  });

  test('the pitch of A4 moves every string', () async {
    await tuner().start();
    container.read(a4Provider.notifier).set(432);
    fakes.microphone.pluckString(108);
    expect(state().reading!.cents, closeTo(0, 1));
  });

  test('the chromatic tuner names any note', () async {
    await setUpWith({'instrument': 'chromatic'});
    await tuner().start();
    fakes.microphone.pluckString(311.13);
    expect(state().reading!.target, Note.parse('Eb4'));
    expect(state().reading!.string, isNull);
    expect(state().tuned, isEmpty);
  });

  test('hears the lowest string of a 5-string bass', () async {
    await setUpWith({'instrument': 'bass5'});
    await tuner().start();
    fakes.microphone.pluckString(30.868);
    expect(state().reading!.string, 0);
    expect(state().reading!.inTune, isTrue);
  });

  test('uses the sample rate of the system', () async {
    fakes.microphone.sampleRate = 48000;
    await tuner().start();
    fakes.microphone.pluckString(110);
    expect(state().reading!.cents, closeTo(0, 1));
  });

  test('another instrument starts over', () async {
    await tuner().start();
    await tuner().selectString(1);
    fakes.microphone.pluckString(110);
    expect(state().tuned, {1});
    container
        .read(selectionProvider.notifier)
        .setInstrument(Instrument.byName('ukulele'));
    expect(state().tuned, isEmpty);
    expect(state().selectedString, isNull);
    expect(state().status, TunerStatus.listening);
    fakes.microphone.pluckString(392);
    expect(state().reading!.string, 0);
  });

  group('microphone', () {
    test('starts by itself only when already allowed', () async {
      await tuner().startIfAllowed();
      expect(state().status, TunerStatus.stopped);
      expect(fakes.microphone.starts, 0);
      fakes.microphone.allowed = true;
      await tuner().startIfAllowed();
      expect(state().status, TunerStatus.listening);
    });

    test('refused, then allowed', () async {
      fakes.microphone.error =
          const MicrophoneException(MicrophoneProblem.permissionDenied);
      await tuner().start();
      expect(state().status, TunerStatus.stopped);
      expect(state().problem, MicrophoneProblem.permissionDenied);
      fakes.microphone.error = null;
      await tuner().start();
      expect(state().status, TunerStatus.listening);
      expect(state().problem, isNull);
    });

    test('unplugged', () async {
      await tuner().start();
      await fakes.microphone.controller!.close();
      expect(state().status, TunerStatus.stopped);
      expect(state().problem, MicrophoneProblem.unavailable);
    });

    test('stopped while the permission is asked', () async {
      final gate = fakes.microphone.gate = Completer();
      final starting = tuner().start();
      expect(state().status, TunerStatus.starting);
      await tuner().stop();
      gate.complete();
      await starting;
      expect(state().status, TunerStatus.stopped);
      expect(fakes.microphone.running, isFalse);
    });

    test('stopped and started again while the permission is asked', () async {
      final gate = fakes.microphone.gate = Completer();
      final first = tuner().start();
      await tuner().stop();
      final second = tuner().start();
      gate.complete();
      await first;
      await second;
      expect(state().status, TunerStatus.listening);
      expect(fakes.microphone.listening, isTrue);
    });

    test('released when the app is hidden', () async {
      expect(tuner().suspend(), isFalse);
      await tuner().start();
      expect(tuner().suspend(), isTrue);
      expect(fakes.microphone.running, isFalse);
      expect(state().status, TunerStatus.stopped);
    });
  });

  group('reference note', () {
    test('plays the first string, then the chosen one', () async {
      await tuner().toggleTone();
      expect(fakes.player.playing, closeTo(82.407, 0.05));
      expect(state().selectedString, 0);
      await tuner().selectString(1);
      expect(fakes.player.playing, closeTo(110, 0.05));
      await tuner().toggleTone();
      expect(fakes.player.playing, isNull);
      expect(state().playing, isNull);
      // Chosen by hand: kept.
      expect(state().selectedString, 1);
    });

    test('is A4 for the chromatic tuner, at the chosen pitch', () async {
      await setUpWith({'instrument': 'chromatic', 'a4': 442});
      await tuner().toggleTone();
      expect(fakes.player.playing, closeTo(442, 0.05));
      container.read(a4Provider.notifier).set(443);
      expect(fakes.player.playing, closeTo(443, 0.05));
    });

    test('the tuner does not listen to itself, then resumes', () async {
      await tuner().start();
      await tuner().toggleTone();
      expect(state().status, TunerStatus.stopped);
      expect(fakes.microphone.listening, isFalse);
      await tuner().toggleTone();
      expect(state().status, TunerStatus.listening);
      // No string was chosen: back to recognising them.
      expect(state().selectedString, isNull);
    });

    test('stops when listening starts', () async {
      await tuner().toggleTone();
      await tuner().start();
      expect(fakes.player.playing, isNull);
      expect(state().status, TunerStatus.listening);
    });

    test('stops with another instrument', () async {
      await tuner().toggleTone();
      container
          .read(selectionProvider.notifier)
          .setInstrument(Instrument.byName('violin'));
      await pumpEventQueue();
      expect(fakes.player.playing, isNull);
    });

    test('a failure is reported', () async {
      fakes.player.error = StateError('no output');
      await tuner().toggleTone();
      expect(state().playing, isNull);
      expect(state().toneFailed, isTrue);
    });
  });
}
