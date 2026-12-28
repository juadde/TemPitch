import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';

/// Plays one sound at a time, in a loop unless told otherwise.
abstract interface class LoopPlayer {
  /// Replaces the sound being played, if any. [wav]: a whole WAV file.
  Future<void> play(Uint8List wav, {bool loop = true});
  Future<void> stop();

  /// How long the sound has been playing, possibly counted again from zero
  /// at each turn; null when nothing plays.
  Duration? get position;
}

class SoLoudLoopPlayer implements LoopPlayer {
  static const _fade = Duration(milliseconds: 60);

  /// Tells the sounds of the engine apart.
  static int _count = 0;

  final _soloud = SoLoud.instance;
  AudioSource? _source;
  SoundHandle? _handle;

  /// Last request: a slower, older one gives up.
  int _request = 0;

  @override
  Future<void> play(Uint8List wav, {bool loop = true}) async {
    final request = ++_request;
    if (!_soloud.isInitialized) await _soloud.init();
    if (request != _request) return;
    final source = await _soloud.loadMem('loop-${_count++}.wav', wav);
    if (request != _request) {
      await _soloud.disposeSource(source);
      return;
    }
    _release();
    _source = source;
    _handle = _soloud.play(source, looping: loop);
  }

  @override
  Future<void> stop() async {
    _request++;
    _release();
  }

  @override
  Duration? get position {
    final handle = _handle;
    if (handle == null || !_soloud.isInitialized) return null;
    return _soloud.getPosition(handle);
  }

  void _release() {
    final source = _source;
    _source = null;
    _handle = null;
    if (source == null || !_soloud.isInitialized) return;
    _soloud.disposeSource(source, fadeOut: _fade).ignore();
  }
}
