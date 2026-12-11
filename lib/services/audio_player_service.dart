import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioPlayerService {
  late final AudioPlayer _audioPlayer = AudioPlayer()..onPlayerComplete.listen((_) => speaking.value = false);

  /// True while the student's spoken reply is playing.
  final ValueNotifier<bool> speaking = ValueNotifier(false);

  int _playToken = 0;

  /// Plays [filePath] after [delay] (so the student can react first).
  /// A later play or [stopAudio] cancels a pending one.
  Future<void> playFile(String filePath, {Duration delay = Duration.zero}) async {
    final token = ++_playToken;
    try {
      await _audioPlayer.stop();
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      if (token != _playToken) return;
      speaking.value = true;
      await _audioPlayer.play(DeviceFileSource(filePath));
    } catch (e) {
      speaking.value = false;
      debugPrint('Error playing audio: $e');
    }
  }

  Future<void> stopAudio() async {
    _playToken++;
    speaking.value = false;
    try {
      await _audioPlayer.stop();
    } catch (e) {
      debugPrint('Error stopping audio: $e');
    }
  }

  void dispose() {
    _audioPlayer.dispose();
    speaking.dispose();
  }
}
