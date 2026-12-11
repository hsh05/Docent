import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short game sounds in assets/sfx/ (made by tool/generate_sfx.py).
enum Sfx { correct, weak, wrong, streak, won, lost, buy, rankup }

class SfxService {
  late final AudioPlayer _player = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  bool muted = false;

  Future<void> play(Sfx sound) async {
    if (muted) return;
    try {
      await _player.stop();
      await _player.play(AssetSource('sfx/${sound.name}.wav'), volume: 0.6);
    } catch (e) {
      debugPrint('Could not play ${sound.name}: $e');
    }
  }

  void dispose() => _player.dispose();
}
