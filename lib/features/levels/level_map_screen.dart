import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:world_puzzle/features/worlds/domain/progression_controller.dart' show progressionProvider;
import 'package:world_puzzle/features/worlds/domain/world_level_model.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';


class LevelMapScreen extends ConsumerWidget {
  const LevelMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progAsync = ref.watch(progressionProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.secondaryNavy,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Worlds',
          onPressed: () => context.go(AppRoutes.worlds),
        ),
        title: const Text('Crystal Haven Levels'),
      ),
      body: SafeArea(
        child: progAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.crystalCyan),
          ),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (snap) {
            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: SeedCatalog.crystalHavenLevels.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final level = SeedCatalog.crystalHavenLevels[index];
                final rec = snap.levels[level.levelId];
                final unlocked = rec?.unlocked ?? (level.number == 1);
                final stars = rec?.bestStars ?? 0;

                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: unlocked
                          ? AppColors.mysticPurple
                          : AppColors.secondaryNavy,
                      child: unlocked
                          ? Text(
                              '${level.number}',
                              style: const TextStyle(
                                color: AppColors.cloudWhite,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : const Icon(Icons.lock, color: AppColors.mutedBlue),
                    ),
                    title: Text(
                      level.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: unlocked
                            ? AppColors.cloudWhite
                            : AppColors.mutedBlue,
                      ),
                    ),
                    subtitle: Text(
                      unlocked ? level.objective : 'Complete previous level to unlock',
                      style: const TextStyle(color: AppColors.mutedBlue),
                    ),
                    trailing: unlocked
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(3, (i) {
                              return Icon(
                                i < stars ? Icons.star : Icons.star_border,
                                color: AppColors.royalGold,
                                size: 20,
                              );
                            }),
                          )
                        : null,
                    onTap: unlocked
                        ? () => context.go('${AppRoutes.gameplay}/${level.levelId}')
                        : null,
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