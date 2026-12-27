import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tempitch/audio/microphone.dart';
import 'package:tempitch/audio/tone_player.dart';
import 'package:tempitch/state/settings.dart';
import 'package:tempitch/state/tuner.dart';
import 'package:tempitch/ui/tuner_page.dart';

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

  void silence() => hear(Float64List(sampleRate));
}

class FakeTonePlayer implements TonePlayer {
  double? playing;
  Object? error;

  @override
  Future<void> play(double frequency) async {
    if (error case final error?) throw error;
    playing = frequency;
  }

  @override
  Future<void> stop() async => playing = null;

  @override
  Future<void> dispose() async {}
}

class Fakes {
  Fakes(this.prefs);

  static Future<Fakes> create([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    return Fakes(await SharedPreferences.getInstance());
  }

  final SharedPreferences prefs;
  final microphone = FakeMicrophone();
  final player = FakeTonePlayer();
  final awake = <bool>[];

  List<Override> get overrides => [
        sharedPreferencesProvider.overrideWithValue(prefs),
        microphoneProvider.overrideWithValue(microphone),
        tonePlayerProvider.overrideWithValue(player),
        keepAwakeProvider.overrideWithValue((on) async => awake.add(on)),
      ];
}
