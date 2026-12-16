import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:world_puzzle/service/audio_manager.dart';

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
  ) {
    if (!soundEnabled || !_canPlay(key)) return Future<void>.value();

    final filename = switch (key) {
      'tap' => 'ui_click.wav',
      'pickup' => 'puzzle_pickup.wav',
      'place' => 'puzzle_place.wav',
      'success' => 'answer_correct.wav',
      'coin' => 'coin_collect.wav',
      'hint' => 'hint_use.wav',
      'error' => 'answer_wrong.wav',
      _ => 'ui_click.wav',
    };

    // Do not await clip completion: gameplay feedback must remain responsive.
    unawaited(AudioManager.instance.playSfx(filename));
    return Future<void>.value();
  }

  static Future<void> _playNamedSound(String filename, String key) {
    if (!soundEnabled || !_canPlay(key)) return Future<void>.value();
    unawaited(AudioManager.instance.playSfx(filename));
    return Future<void>.value();
  }

  static Future<void> achievementUnlock() {
    return _playNamedSound('achievement_unlock.wav', 'achievement_unlock');
  }

  static Future<void> levelUnlock() {
    return _playNamedSound('level_unlock.wav', 'level_unlock');
  }

  static Future<void> navigation() {
    return _playNamedSound('ui_navigation.wav', 'navigation');
  }

  static Future<void> planetSelect() async {
    await _playNamedSound('planet_select.wav', 'planet_select');
    await _vibrate(HapticFeedback.selectionClick, 'planet_select');
  }

  static Future<void> levelSelect() async {
    await _playNamedSound('level_select.wav', 'level_select');
    await _vibrate(HapticFeedback.selectionClick, 'level_select');
  }

  static Future<void> dailyBonus() async {
    await _playNamedSound('daily_bonus.wav', 'daily_bonus');
    await _vibrate(HapticFeedback.mediumImpact, 'daily_bonus');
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
    await _playNamedSound('puzzle_complete.wav', 'level_complete');
    if (vibrationEnabled &&
        _canPlay('vib_level_complete',
            minGap: const Duration(milliseconds: 140))) {
      try {
        await HapticFeedback.mediumImpact();
        await Future.delayed(const Duration(milliseconds: 90));
        await HapticFeedback.heavyImpact();
      } catch (e) {
        debugPrint('FeedbackService level-complete haptic error: $e');
      }
    }
  }

  static Future<void> coin() async {
    await _playSystemSound(SystemSoundType.click, 'coin');
    await _vibrate(HapticFeedback.lightImpact, 'coin');
  }

  static Future<void> hint() async {
    await _playSystemSound(SystemSoundType.click, 'hint');
    await _vibrate(HapticFeedback.mediumImpact, 'hint');
  }

  static Future<void> gem() async {
    await _playNamedSound('gem_collect.wav', 'gem');
    await _vibrate(HapticFeedback.lightImpact, 'gem');
  }

  static Future<void> star() async {
    await _playNamedSound('star_reward.wav', 'star');
    await _vibrate(HapticFeedback.mediumImpact, 'star');
  }

  static Future<void> rewardClaim() async {
    await _playNamedSound('reward_claim.wav', 'reward_claim');
    await _vibrate(HapticFeedback.mediumImpact, 'reward_claim');
  }

  static Future<void> error() async {
    await _playSystemSound(SystemSoundType.alert, 'error');
    await _vibrate(HapticFeedback.vibrate, 'error');
  }
}
