import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:world_puzzle/features/rewards/reward_model.dart';
import 'package:world_puzzle/features/rewards/reward_screen.dart';
import 'package:world_puzzle/features/worlds/domain/progression_controller.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RewardScreen();
  }
}

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewardsAsync = ref.watch(rewardsStoreProvider);
    final crystals = ref.watch(progressionProvider).valueOrNull?.crystals ?? 0;

    final ownedIds = ((rewardsAsync.valueOrNull?['owned']) as List<String>?) ??
        const <String>[];
    final equippedId = rewardsAsync.valueOrNull?['equipped'] as String?;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.secondaryNavy,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Home',
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: Text('Inventory • $crystals Crystals'),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: RewardsCatalog.cosmetics.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final item = RewardsCatalog.cosmetics[index];
            final isOwned = ownedIds.contains(item.id);
            final isEquipped = equippedId == item.id;

            return Card(
              child: ListTile(
                leading: const Icon(
                  Icons.auto_awesome,
                  color: AppColors.crystalCyan,
                ),
                title: Text(item.name),
                subtitle: Text(
                  isOwned
                      ? '${item.category} • Owned'
                      : '${item.category} • Cost: ${item.crystalCost} Crystals',
                  style: const TextStyle(color: AppColors.mutedBlue),
                ),
                trailing: ElevatedButton(
                  onPressed: isEquipped
                      ? null
                      : () async {
                          final msg = await ref
                              .read(rewardsStoreProvider.notifier)
                              .buyOrEquipCosmetic(item);
                          await ref.read(progressionProvider.notifier).load();
                          if (context.mounted && msg != null) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(msg)));
                          }
                        },
                  child: Text(
                    isEquipped ? 'Equipped' : (isOwned ? 'Equip' : 'Unlock'),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}