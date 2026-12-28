import 'package:flutter_soloud/flutter_soloud.dart';

import 'tone.dart';

/// Plays one steady note at a time.
abstract interface class TonePlayer {
  /// Replaces the note being played, if any.
  Future<void> play(double frequency);
  Future<void> stop();
  Future<void> dispose();
}

class SoLoudTonePlayer implements TonePlayer {
  static const _fade = Duration(milliseconds: 60);

  final _soloud = SoLoud.instance;
  AudioSource? _source;
  SoundHandle? _handle;

  /// Last request: a slower, older one gives up.
  int _request = 0;

  @override
  Future<void> play(double frequency) async {
    final request = ++_request;
    if (!_soloud.isInitialized) await _soloud.init();
    if (request != _request) return;
    final source = await _soloud.loadMem(
      'tone-$frequency.wav',
      toneWav(frequency),
    );
    if (request != _request) {
      await _soloud.disposeSource(source);
      return;
    }
    _release();
    _source = source;
    _handle = _soloud.play(source, looping: true, fadeIn: _fade);
  }

  @override
  Future<void> stop() async {
    _request++;
    _release();
  }

  void _release() {
    final source = _source;
    final handle = _handle;
    _source = null;
    _handle = null;
    if (source == null || handle == null) return;
    _soloud.disposeSource(source, fadeOut: _fade).ignore();
  }

  @override
  Future<void> dispose() async {
    _request++;
    _source = null;
    _handle = null;
    if (_soloud.isInitialized) _soloud.deinit();
  }
}
