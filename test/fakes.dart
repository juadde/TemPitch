import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tempitch/audio/loop_player.dart';
import 'package:tempitch/audio/microphone.dart';
import 'package:tempitch/audio/pitch_detector.dart';
import 'package:tempitch/state/metronome.dart';
import 'package:tempitch/state/settings.dart';
import 'package:tempitch/state/tuner.dart';
import 'package:tempitch/ui/home_page.dart';

import 'signals.dart';

/// A microphone that hears what the test plays.
class FakeMicrophone implements Microphone {
  bool allowed = false;
  Object? error;

  /// Set to make [start] wait, as while the system asks for permission.
  Completer<void>? gate;
  StreamController<Uint8List>? controller;
  int starts = 0;

  /// Taken by the app: the system shows its indicator.
  bool running = false;

  bool get listening => running && (controller?.hasListener ?? false);

  @override
  int sampleRate = testRate;

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<Stream<Uint8List>> start() async {
    starts++;
    await gate?.future;
    if (error case final error?) throw error;
    running = true;
    return (controller = StreamController(sync: true)).stream;
  }

  @override
  Future<void> stop() async => running = false;

  @override
  Future<void> dispose() async {}

  void hear(Float64List samples) => controller!.add(pcm16(samples));

  /// One second of a string.
  void pluckString(double frequency) =>
      hear(pluck(frequency, length: sampleRate, rate: sampleRate));

  /// Long enough for the last reading to go away.
  void silence() => hear(Float64List(3 * sampleRate));
}

/// Keeps the sound it is given, to look into it.
class FakeLoopPlayer implements LoopPlayer {
  Uint8List? wav;
  int plays = 0;
  bool? looping;
  Object? error;

  @override
  Duration? position;

  @override
  Future<void> play(Uint8List wav, {bool loop = true}) async {
    if (error case final error?) throw error;
    this.wav = wav;
    looping = loop;
    plays++;
    position = Duration.zero;
  }

  @override
  Future<void> stop() async => wav = position = null;

  /// Frequency of the note being played, measured on its sound.
  double? get playing {
    final wav = this.wav;
    if (wav == null) return null;
    const window = 8192;
    return PitchDetector(
      sampleRate: testRate,
      windowSize: window,
      maxFrequency: 2100,
    ).detect(Float64List.sublistView(samplesOf(wav), 0, window))?.frequency;
  }
}

class Fakes {
  Fakes(this.prefs);

  static Future<Fakes> create([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    return Fakes(await SharedPreferences.getInstance());
  }

  final SharedPreferences prefs;
  final microphone = FakeMicrophone();
  final player = FakeLoopPlayer();
  final metronomePlayer = FakeLoopPlayer();
  final awake = <bool>[];

  List<Override> get overrides => [
        sharedPreferencesProvider.overrideWithValue(prefs),
        microphoneProvider.overrideWithValue(microphone),
        tonePlayerProvider.overrideWithValue(player),
        metronomePlayerProvider.overrideWithValue(metronomePlayer),
        keepAwakeProvider.overrideWithValue((on) async => awake.add(on)),
      ];
}
