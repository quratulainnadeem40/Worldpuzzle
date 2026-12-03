import 'package:world_puzzle/core/services/haptic_service.dart';


import '../../core/services/sound_service.dart';

abstract final class GameplayFeedback {
  static Future<void> onMove({
    required bool hapticsEnabled,
    required bool soundEnabled,
  }) async {
    await HapticsService.lightTap(enabled: hapticsEnabled);
    await SoundService.tap(enabled: soundEnabled);
  }

  static Future<void> onHint({
    required bool hapticsEnabled,
    required bool soundEnabled,
  }) async {
    await HapticsService.selection(enabled: hapticsEnabled);
    await SoundService.tap(enabled: soundEnabled);
  }

  static Future<void> onLevelComplete({
    required bool hapticsEnabled,
    required bool soundEnabled,
  }) async {
    await HapticsService.success(enabled: hapticsEnabled);
    await SoundService.success(enabled: soundEnabled);
  }
}