import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:world_puzzle/features/daily/daily_puzzle_generator.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';


class DailyPuzzleScreen extends StatelessWidget {
  const DailyPuzzleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dailyLevel = DailyPuzzleGenerator.forDate(now);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.secondaryNavy,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Home',
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: const Text('Daily Puzzle'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    dailyLevel.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.crystalCyan,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    dailyLevel.objective,
                    style: const TextStyle(color: AppColors.mutedBlue),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Reward: +${dailyLevel.baseXp} XP • Works Offline',
                    style: const TextStyle(
                      color: AppColors.royalGold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: () => context.go(AppRoutes.levelMap),
                    child: const Text('Play Crystal Haven Levels'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}