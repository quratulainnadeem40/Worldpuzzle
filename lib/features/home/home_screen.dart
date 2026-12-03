import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:world_puzzle/features/profile/profile_controller.dart';
import 'package:world_puzzle/features/worlds/domain/progression_controller.dart';
import 'package:world_puzzle/features/worlds/domain/world_level_model.dart';
import '../../app/router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';


class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(playerProfileProvider);
    final progAsync = ref.watch(progressionProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.secondaryNavy,
        title: const Text('WorldPuzzle Hub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => context.go(AppRoutes.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.crystalCyan),
          ),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (profile) {
            final name = profile?.displayName ?? 'Explorer';
            final snap = progAsync.valueOrNull;
            final totalXp = snap?.totalXp ?? 0;
            final crystals = snap?.crystals ?? 0;
            final playerLevel = snap?.playerLevel ?? 1;

            var nextLevel = SeedCatalog.crystalHavenLevels.first;
            if (snap != null) {
              for (final lvl in SeedCatalog.crystalHavenLevels) {
                final rec = snap.levels[lvl.levelId];
                if ((rec?.unlocked ?? false) && !(rec?.completed ?? false)) {
                  nextLevel = lvl;
                  break;
                }
              }
            }

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.mysticPurple,
                          child: Icon(
                            Icons.person,
                            color: AppColors.cloudWhite,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Lv. $playerLevel • $totalXp XP • $crystals Crystals',
                                style: const TextStyle(
                                  color: AppColors.royalGold,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Crystal Haven (World 01)',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.crystalCyan,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Next: Level ${nextLevel.number} — ${nextLevel.title}',
                          style: const TextStyle(color: AppColors.mutedBlue),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => context.go(
                              '${AppRoutes.gameplay}/${nextLevel.levelId}',
                            ),
                            child: const Text('Continue Playing'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.worlds),
                  child: const Text('Explore Worlds & Level Map'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.daily),
                  child: const Text('Daily Puzzle'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.go(AppRoutes.achievements),
                        child: const Text('Achievements'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.go(AppRoutes.inventory),
                        child: const Text('Inventory'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}