import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class FeedbackService {
  static bool soundEnabled = true;
  static bool vibrationEnabled = true;

  static final Map<String, DateTime> _lastPlayedAt = {};

  static bool _canPlay(
    String key, {
    Duration minGap = const Duration(milliseconds: 90),
  }) {
    final now = DateTime.now();
    final previous = _lastPlayedAt[key];
    if (previous != null && now.difference(previous) < minGap) {
      return false;
    }
    _lastPlayedAt[key] = now;
    return true;
  }

  static Future<void> _playSystemSound(
    SystemSoundType type,
    String key,
  ) async {
    if (!soundEnabled || !_canPlay(key)) return;
    try {
      await SystemSound.play(type);
    } catch (e) {
      debugPrint('FeedbackService sound error ($key): $e');
    }
  }

  static Future<void> _vibrate(
    Future<void> Function() action,
    String key,
  ) async {
    if (!vibrationEnabled ||
        !_canPlay('vib_$key', minGap: const Duration(milliseconds: 70))) {
      return;
    }
    try {
      await action();
    } catch (e) {
      debugPrint('FeedbackService haptic error ($key): $e');
    }
  }

  static Future<void> tap() async {
    await _playSystemSound(SystemSoundType.click, 'tap');
    await _vibrate(HapticFeedback.lightImpact, 'tap');
  }

  static Future<void> pickup() async {
    await _playSystemSound(SystemSoundType.click, 'pickup');
    await _vibrate(HapticFeedback.selectionClick, 'pickup');
  }

  static Future<void> place() async {
    await _playSystemSound(SystemSoundType.click, 'place');
    await _vibrate(HapticFeedback.lightImpact, 'place');
  }

  static Future<void> success() async {
    await _playSystemSound(SystemSoundType.click, 'success');
    if (vibrationEnabled &&
        _canPlay('vib_success', minGap: const Duration(milliseconds: 140))) {
      try {
        await HapticFeedback.mediumImpact();
        await Future.delayed(const Duration(milliseconds: 90));
        await HapticFeedback.heavyImpact();
      } catch (e) {
        debugPrint('FeedbackService success haptic error: $e');
      }
    }
  }

  static Future<void> levelComplete() async {
    await success();
  }

  static Future<void> coin() async {
    await _playSystemSound(SystemSoundType.click, 'coin');
    await _vibrate(HapticFeedback.lightImpact, 'coin');
  }

  static Future<void> hint() async {
    await _playSystemSound(SystemSoundType.click, 'hint');
    await _vibrate(HapticFeedback.mediumImpact, 'hint');
  }

  static Future<void> error() async {
    await _playSystemSound(SystemSoundType.alert, 'error');
    await _vibrate(HapticFeedback.vibrate, 'error');
  }
}