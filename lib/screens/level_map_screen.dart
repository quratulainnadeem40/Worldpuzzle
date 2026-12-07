import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

class LevelMapScreen extends StatelessWidget {
  final PlanetConfig planet;
  const LevelMapScreen({super.key, required this.planet});

  @override
  Widget build(BuildContext context) {
    final primaryColor = planet.gradientColors.first;
    final secondaryColor = planet.gradientColors.length > 1
        ? planet.gradientColors[1]
        : primaryColor;

    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 1.3,
                colors: [
                  secondaryColor.withValues(alpha: 0.7),
                  AppColors.midnightNavy,
                ],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 520;

                  return Column(
                    children: [
                      // Header Bar
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          isCompact ? 8 : 12,
                          isCompact ? 8 : 12,
                          isCompact ? 8 : 12,
                          6,
                        ),
                        child: Row(
                          children: [
                            ArcadeButton(
                              padding: EdgeInsets.symmetric(
                                horizontal: isCompact ? 9 : 12,
                                vertical: isCompact ? 6 : 8,
                              ),
                              onTap: () => Navigator.pop(context),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.arrow_back_rounded, size: 17),
                                  SizedBox(width: 4),
                                  Text(
                                    'Worlds',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${planet.id}. ${planet.name} Planet',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: isCompact ? 15 : 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    planet.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: isCompact ? 10 : 12,
                                      color: AppColors.royalGold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.deepSlate,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.royalGold,
                                  ),
                                ),
                                child: Text(
                                  '★ ${state.getPlanetCompletedStages(planet.id)}/8',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.royalGold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 8-Stage Grid
                      Expanded(
                        child: GridView.builder(
                          padding: EdgeInsets.symmetric(
                            horizontal: isCompact ? 12 : 24,
                            vertical: isCompact ? 8 : 12,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isCompact ? 2 : 4,
                            crossAxisSpacing: isCompact ? 10 : 14,
                            mainAxisSpacing: isCompact ? 10 : 14,
                            childAspectRatio: isCompact ? 1.45 : 1.25,
                          ),
                          itemCount: 8,
                          itemBuilder: (context, idx) {
                            final stage = idx + 1;
                            final stars =
                                state.stageStars['${planet.id}_$stage'] ?? 0;
                            final prevStars = stage == 1
                                ? 3
                                : (state.stageStars['${planet.id}_${stage - 1}'] ??
                                    0);
                            final isUnlocked = prevStars > 0;

                            return ArcadeButton(
                              gradient: isUnlocked
                                  ? [primaryColor, secondaryColor]
                                  : const [
                                      Color(0xFF334155),
                                      Color(0xFF1E293B),
                                    ],
                              borderColor:
                                  isUnlocked ? Colors.white70 : Colors.white24,
                              onTap: () {
                                if (!isUnlocked) {
                                  FeedbackService.error();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Complete Stage ${stage - 1} first to unlock Stage $stage!',
                                      ),
                                      duration: const Duration(seconds: 1),
                                    ),
                                  );
                                  return;
                                }
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => GameplayScreen(
                                      planet: planet,
                                      stage: stage,
                                    ),
                                  ),
                                );
                              },
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (!isUnlocked)
                                      const Icon(
                                        Icons.lock_rounded,
                                        color: Colors.white54,
                                        size: 24,
                                      )
                                    else ...[
                                      Text(
                                        'Level $stage',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: List.generate(3, (sIdx) {
                                          return Icon(
                                            Icons.star_rounded,
                                            size: 16,
                                            color: sIdx < stars
                                                ? AppColors.royalGold
                                                : Colors.black38,
                                          );
                                        }),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}