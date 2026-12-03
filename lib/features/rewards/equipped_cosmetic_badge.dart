import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:world_puzzle/features/rewards/equipped_cosmetic_helper.dart';
import 'package:world_puzzle/features/rewards/reward_screen.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';


class EquippedCosmeticBadge extends ConsumerWidget {
  const EquippedCosmeticBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewardsAsync = ref.watch(rewardsStoreProvider);
    final equippedId = rewardsAsync.valueOrNull?['equipped'] as String?;
    final visual = EquippedCosmeticHelper.resolve(equippedId);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.secondaryNavy,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: visual.accentColor.withValues(alpha: 0.7),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome,
            size: 16,
            color: visual.accentColor,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            visual.label,
            style: TextStyle(
              color: visual.accentColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}