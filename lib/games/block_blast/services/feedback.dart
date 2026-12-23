import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'storage.dart';

/// Awaaz aur vibration. Settings se on/off hoti hain.
class Fb {
  static final List<AudioPlayer> _pool = List.generate(5, (_) => AudioPlayer());
  static int _i = 0;

  static Future<void> sfx(String name, {double vol = 0.7}) async {
    if (!settings.snd) return;
    try {
      final p = _pool[_i % _pool.length];
      _i++;
      await p.stop();
      await p.play(AssetSource('block_blast/sfx/$name.wav'), volume: vol);
    } catch (_) {
      // Awaaz na chale to game nahi rukni chahiye.
    }
  }

  static void light() {
    if (settings.vib) HapticFeedback.lightImpact();
  }

  static void medium() {
    if (settings.vib) HapticFeedback.mediumImpact();
  }

  static void heavy() {
    if (settings.vib) HapticFeedback.heavyImpact();
  }
}
