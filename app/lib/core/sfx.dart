import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';

/// Efectos de sonido cortos. Los archivos están en assets/sounds/<nombre>.wav
/// Nombres: tick, boom, correct, wrong, go, buzzer, win, flip, coin.
class Sfx {
  static bool enabled = true;
  static final Map<String, AudioPlayer> _players = {};
  static const _names = ['tick', 'boom', 'correct', 'wrong', 'go', 'buzzer', 'win', 'flip', 'coin'];

  static Future<void> init(AppState s) async {
    enabled = s.sound;
    s.addListener(() => enabled = s.sound);
    for (final n in _names) {
      final p = AudioPlayer();
      await p.setPlayerMode(PlayerMode.lowLatency);
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setSource(AssetSource('sounds/$n.wav'));
      _players[n] = p;
    }
  }

  static Future<void> play(String name) async {
    if (!enabled) return;
    final p = _players[name];
    if (p == null) return;
    try {
      await p.stop();
      await p.resume();
    } catch (_) {}
  }

  static void vibrate({bool heavy = false}) {
    heavy ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact();
  }
}
