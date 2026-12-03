import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/app/theme/app_colors.dart';
import 'package:world_puzzle/features/rewards/equipped_cosmetic_helper.dart';
import 'package:world_puzzle/features/rewards/reward_model.dart';

void main() {
  group('RewardsCatalog & EquippedCosmeticHelper', () {
    test('achievements and cosmetics catalogs contain valid positive rewards/costs', () {
      expect(RewardsCatalog.achievements, isNotEmpty);
      for (final ach in RewardsCatalog.achievements) {
        expect(ach.id, isNotEmpty);
        expect(ach.crystalReward, greaterThan(0));
        expect(ach.requiredCompletedLevels, greaterThan(0));
      }

      expect(RewardsCatalog.cosmetics, isNotEmpty);
      for (final cos in RewardsCatalog.cosmetics) {
        expect(cos.id, isNotEmpty);
        expect(cos.crystalCost, greaterThan(0));
      }
    });

    test('EquippedCosmeticHelper resolves known and unknown cosmetic IDs safely', () {
      final gold = EquippedCosmeticHelper.resolve('cos_trail_gold');
      expect(gold.label, 'Royal Gold Aura');
      expect(gold.accentColor, AppColors.royalGold);

      final fallback = EquippedCosmeticHelper.resolve(null);
      expect(fallback.id, 'none');
      expect(fallback.accentColor, AppColors.mutedBlue);
    });
  });
}