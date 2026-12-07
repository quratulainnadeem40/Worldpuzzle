import 'package:flutter/services.dart';

class FeedbackService {
  static bool soundEnabled = true;
  static bool vibrationEnabled = true;

  static Future<void> tap() async {
    if (soundEnabled) {
      await SystemSound.play(SystemSoundType.click);
    }
    if (vibrationEnabled) {
      await HapticFeedback.lightImpact();
    }
  }

  static Future<void> success() async {
    if (soundEnabled) {
      await SystemSound.play(SystemSoundType.click);
    }
    if (vibrationEnabled) {
      await HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 90));
      await HapticFeedback.heavyImpact();
    }
  }

  static Future<void> error() async {
    if (soundEnabled) {
      await SystemSound.play(SystemSoundType.alert);
    }
    if (vibrationEnabled) {
      await HapticFeedback.vibrate();
    }
  }
}