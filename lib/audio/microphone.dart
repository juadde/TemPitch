import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

/// Why no sound comes from the microphone.
enum MicrophoneProblem { permissionDenied, unavailable }

class MicrophoneException implements Exception {
  const MicrophoneException(this.problem, [this.details]);

  final MicrophoneProblem problem;
  final Object? details;

  @override
  String toString() => 'MicrophoneException($problem, $details)';
}

/// A source of sound: 16-bit little-endian mono PCM.
abstract interface class Microphone {
  /// Rate of the last stream started: the system may impose its own.
  int get sampleRate;

  /// Whether [start] can listen right away, without asking the user.
  Future<bool> isAllowed();

  /// Throws a [MicrophoneException] when there is nothing to listen to.
  Future<Stream<Uint8List>> start();
  Future<void> stop();
  Future<void> dispose();
}

/// The microphone of the device, on every platform.
class DeviceMicrophone implements Microphone {
  static const _preferredRate = 44100;

  AudioRecorder? _recorder;

  @override
  int sampleRate = _preferredRate;

  @override
  Future<bool> isAllowed() async {
    // Browsers only start audio after a click.
    if (kIsWeb) return false;
    final recorder = _recorder ??= AudioRecorder();
    return recorder.hasPermission(request: false);
  }

  @override
  Future<Stream<Uint8List>> start() async {
    final recorder = _recorder ??= AudioRecorder();
    try {
      if (!await recorder.hasPermission()) {
        throw const MicrophoneException(MicrophoneProblem.permissionDenied);
      }
      sampleRate = _preferredRate;
      await recorder.setOnConfigChanged(
        (config) => sampleRate = config.sampleRate,
      );
      return await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _preferredRate,
          numChannels: 1,
          // Made for voices, these filters eat the sound of the strings.
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
          androidConfig: AndroidRecordConfig(
            // No filter either, on every device and at a normal level
            // ("unprocessed" is optional for the makers, and fainter).
            audioSource: AndroidAudioSource.voiceRecognition,
            // A headset would switch to the sound quality of a phone call.
            manageBluetooth: false,
          ),
          audioRouteChange: AudioRouteChangeMode.follow,
          streamBufferSize: 2048,
        ),
      );
    } on MicrophoneException {
      rethrow;
    } catch (error) {
      // Browsers report a refusal as an error of the stream.
      final denied = '$error'.contains('NotAllowed');
      throw MicrophoneException(
        denied
            ? MicrophoneProblem.permissionDenied
            : MicrophoneProblem.unavailable,
        error,
      );
    }
  }

  @override
  Future<void> stop() async {
    await _recorder?.stop();
  }

  @override
  Future<void> dispose() async {
    await _recorder?.dispose();
    _recorder = null;
  }
}
