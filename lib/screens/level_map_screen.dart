import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

class LevelMapScreen extends StatelessWidget {
  final PlanetConfig planet;
  const LevelMapScreen({super.key, required this.planet});

  @override
  Widget build(BuildContext context) {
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
                  planet.gradientColors[1].withValues(alpha: 0.7),
                  AppColors.midnightNavy,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Header Bar
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ArcadeButton(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          onTap: () => Navigator.pop(context),
                          child: const Row(
                            children: [
                              Icon(Icons.arrow_back_rounded, size: 18),
                              SizedBox(width: 4),
                              Text('Worlds',
                                  style: TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Column(
                          children: [
                            Text(
                              '${planet.id}. ${planet.name} Planet',
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              planet.subtitle,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.royalGold),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.deepSlate,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.royalGold),
                          ),
                          child: Text(
                            '★ ${state.getPlanetCompletedStages(planet.id)}/8',
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AppColors.royalGold),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 8-Stage Grid
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 10),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: 1.25,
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
                              ? [
                                  planet.gradientColors[0],
                                  planet.gradientColors[1],
                                ]
                              : const [
                                  Color(0xFF334155),
                                  Color(0xFF1E293B),
                                ],
                          borderColor: isUnlocked
                              ? Colors.white70
                              : Colors.white24,
                          onTap: () {
                            if (!isUnlocked) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Complete Stage ${stage - 1} first to unlock Stage $stage!'),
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
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (!isUnlocked)
                                const Icon(Icons.lock_rounded,
                                    color: Colors.white54, size: 24)
                              else ...[
                                Text(
                                  'Level $stage',
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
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
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}