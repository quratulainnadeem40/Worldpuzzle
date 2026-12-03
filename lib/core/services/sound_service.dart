import 'package:flutter/services.dart';

abstract final class SoundService {
  static Future<void> tap({required bool enabled}) async {
    if (!enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  static Future<void> success({required bool enabled}) async {
    if (!enabled) return;
    await SystemSound.play(SystemSoundType.alert);
  }
}