import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class AudioRecorderService {
  late final AudioRecorder _audioRecorder = AudioRecorder();
  StreamSubscription<Amplitude>? _amplitudeSubscription;

  /// Starts recording to a temp file. Returns false if the microphone is unavailable.
  Future<bool> startRecording({required void Function(double db) onAmplitudeChanged}) async {
    try {
      if (!await _audioRecorder.hasPermission()) return false;

      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/docent_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _audioRecorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, numChannels: 1),
        path: filePath,
      );

      await _amplitudeSubscription?.cancel();
      _amplitudeSubscription = _audioRecorder
          .onAmplitudeChanged(const Duration(milliseconds: 50))
          .listen((amplitude) => onAmplitudeChanged(amplitude.current));
      return true;
    } catch (e) {
      debugPrint('Error starting recorder: $e');
      return false;
    }
  }

  /// Stops recording and returns the file path, or null on failure.
  Future<String?> stopRecording() async {
    try {
      await _amplitudeSubscription?.cancel();
      _amplitudeSubscription = null;
      return await _audioRecorder.stop();
    } catch (e) {
      debugPrint('Error stopping recorder: $e');
      return null;
    }
  }

  void dispose() {
    _amplitudeSubscription?.cancel();
    _audioRecorder.dispose();
  }
}
