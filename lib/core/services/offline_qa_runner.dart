import 'package:world_puzzle/core/services/haptic_service.dart';
import 'package:world_puzzle/core/services/release/release_readiness_check.dart';
import 'package:world_puzzle/core/services/save_number_service.dart';
import 'package:world_puzzle/features/rewards/equipped_cosmetic_helper.dart';


import 'sound_service.dart';

abstract final class OfflineQaRunner {
  static Future<Map<String, dynamic>> runSmokeCheck({
    bool soundEnabled = true,
    bool hapticsEnabled = true,
    String? equippedCosmeticId,
  }) async {
    await HapticsService.selection(enabled: hapticsEnabled);
    await SoundService.tap(enabled: soundEnabled);

    final cosmetic = EquippedCosmeticHelper.resolve(equippedCosmeticId);
    final parsedSample = SafeNumberGuard.toInt('100');

    return {
      'appName': ReleaseReadinessCheck.appName,
      'version': ReleaseReadinessCheck.suggestedVersion,
      'offlineFirst': ReleaseReadinessCheck.offlineFirst,
      'cosmeticActive': cosmetic.label,
      'sampleParsedInt': parsedSample,
      'passed': parsedSample == 100,
    };
  }
}