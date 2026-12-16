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
    final minGap = switch (key) {
      'tap' => const Duration(milliseconds: 250),
      'pickup' => const Duration(milliseconds: 140),
      'place' => const Duration(milliseconds: 140),
      'success' => const Duration(milliseconds: 120),
      'error' => const Duration(milliseconds: 120),
      _ => const Duration(milliseconds: 90),
    };
    if (!soundEnabled || !_canPlay(key, minGap: minGap)) {
      return Future<void>.value();
    }

    // Do not await clip completion: gameplay feedback must remain responsive.
    unawaited(
      AudioManager.instance.playEvent(
        _eventForKey(key),
        cooldown: minGap,
      ),
    );
    return Future<void>.value();
  }

  static Future<void> _playNamedSound(String filename, String key) {
    final minGap = key == 'level_complete'
        ? const Duration(milliseconds: 300)
        : const Duration(milliseconds: 140);
    if (!soundEnabled || !_canPlay(key, minGap: minGap)) {
      return Future<void>.value();
    }
    unawaited(
      AudioManager.instance.playEvent(
        _eventForKey(key),
        cooldown: minGap,
      ),
    );
    return Future<void>.value();
  }

  static AudioEvent _eventForKey(String key) {
    return switch (key) {
      'tap' => AudioEvent.tap,
      'pickup' => AudioEvent.pickup,
      'place' => AudioEvent.place,
      'success' => AudioEvent.correct,
      'coin' => AudioEvent.coin,
      'gem' => AudioEvent.gem,
      'hint' => AudioEvent.hint,
      'error' => AudioEvent.wrong,
      'navigation' => AudioEvent.navigation,
      'planet_select' => AudioEvent.planetSelect,
      'level_select' => AudioEvent.levelSelect,
      'daily_bonus' => AudioEvent.dailyBonus,
      'achievement_unlock' => AudioEvent.achievement,
      'level_unlock' => AudioEvent.levelUnlock,
      'level_complete' => AudioEvent.puzzleComplete,
      'star' => AudioEvent.star,
      'reward_claim' => AudioEvent.rewardClaim,
      'shop_purchase' => AudioEvent.shopPurchase,
      'pause' => AudioEvent.pause,
      'resume' => AudioEvent.resume,
      'restart' => AudioEvent.restart,
      _ => AudioEvent.tap,
    };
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

  static Future<void> shopPurchase() async {
    await _playNamedSound('shop_purchase.wav', 'shop_purchase');
    await _vibrate(HapticFeedback.mediumImpact, 'shop_purchase');
  }

  static Future<void> pause() {
    return _playNamedSound('ui_click.wav', 'pause');
  }

  static Future<void> resume() {
    return _playNamedSound('ui_click.wav', 'resume');
  }

  static Future<void> restart() {
    return _playNamedSound('ui_navigation.wav', 'restart');
  }

  static Future<void> error() async {
    await _playSystemSound(SystemSoundType.alert, 'error');
    await _vibrate(HapticFeedback.vibrate, 'error');
  }
}
