import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:world_puzzle/features/worlds/domain/progression_controller.dart';
import 'package:world_puzzle/features/worlds/domain/world_level_model.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';


class WorldsScreen extends ConsumerWidget {
  const WorldsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progAsync = ref.watch(progressionProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.secondaryNavy,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Home',
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: const Text('Worlds'),
      ),
      body: SafeArea(
        child: progAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.crystalCyan),
          ),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (snap) {
            final completedCount = snap.levels.values
                .where((r) => r.worldId == 'world_01_crystal_haven' && r.completed)
                .length;

            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: SeedCatalog.worlds.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final world = SeedCatalog.worlds[index];
                final isUnlocked = world.unlockedByDefault;

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${world.order}. ${world.name}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: isUnlocked
                                      ? AppColors.crystalCyan
                                      : AppColors.mutedBlue,
                                ),
                              ),
                            ),
                            Icon(
                              isUnlocked ? Icons.lock_open : Icons.lock_outline,
                              color: isUnlocked
                                  ? AppColors.success
                                  : AppColors.mutedBlue,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          world.themeSummary,
                          style: const TextStyle(color: AppColors.mutedBlue),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          isUnlocked
                              ? '$completedCount / ${world.totalLevels} Levels Completed'
                              : 'Unlocks in a later expansion phase',
                          style: TextStyle(
                            color: isUnlocked
                                ? AppColors.cloudWhite
                                : AppColors.mutedBlue,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isUnlocked
                                ? () => context.go(AppRoutes.levelMap)
                                : null,
                            child: Text(isUnlocked ? 'Open Level Map' : 'Locked'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}