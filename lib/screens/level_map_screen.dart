import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/eight_planet_screen.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

class LevelMapScreen extends StatefulWidget {
  final PlanetConfig planet;

  const LevelMapScreen({super.key, required this.planet});

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen> {
  // Opens the Eight Planets screen from any planet's level map.
  // Keeps the first route and removes intermediate navigation routes.
  void _openEightPlanets(BuildContext context) {
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const EightPlanetsScreen(),
      ),
      (route) => route.isFirst,
    );
  }

  @override
  void initState() {
    super.initState();
    unawaited(AudioManager.instance.playPlanetMusic(widget.planet.id));
    unawaited(AudioManager.instance.playPlanetVoice(widget.planet.id));
    GameState.instance.recordAnalyticsEvent(
      event: 'planet_opened',
      planetId: widget.planet.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    final planet = widget.planet;
    final primaryColor = planet.gradientColors.first;
    final secondaryColor = planet.gradientColors.length > 1
        ? planet.gradientColors[1]
        : primaryColor;

    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        final completedStages = state.getPlanetCompletedStages(planet.id);

        return Scaffold(
          backgroundColor: AppColors.midnightNavy,
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.75),
                radius: 1.35,
                colors: [
                  secondaryColor.withValues(alpha: 0.54),
                  AppColors.midnightNavy,
                ],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 380;
                  final horizontalPadding = compact ? 10.0 : 16.0;
                  final cardSpacing = compact ? 10.0 : 14.0;
                  const verticalGridPadding = 12.0;
                  final stageCount = state.getPlanetLevelCount(planet.id);
                  const rowCount = 4;

                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      compact ? 8 : 12,
                      horizontalPadding,
                      compact ? 8 : 12,
                    ),
                    child: Column(
                      children: [
                        _PlanetLevelHeader(
                          planet: planet,
                          completedStages: completedStages,
                          compact: compact,
                          onBack: () => _openEightPlanets(context),
                        ),
                        SizedBox(height: compact ? 8 : 12),
                        _PlanetProgress(
                          planetId: planet.id,
                          completedStages: completedStages,
                          primaryColor: primaryColor,
                          compact: compact,
                        ),
                        SizedBox(height: compact ? 6 : 10),
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: LayoutBuilder(
                                builder: (context, gridConstraints) {
                                  final availableCardHeight =
                                      (gridConstraints.maxHeight -
                                              verticalGridPadding * 2 -
                                              cardSpacing * (rowCount - 1)) /
                                          rowCount;
                                  final cardHeight = availableCardHeight < 112
                                      ? 112.0
                                      : availableCardHeight;

                                  return GridView.builder(
                                    key: PageStorageKey<int>(planet.id),
                                    physics: const BouncingScrollPhysics(),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: verticalGridPadding,
                                    ),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: cardSpacing,
                                      mainAxisSpacing: cardSpacing,
                                      mainAxisExtent: cardHeight,
                                    ),
                                    itemCount: planetSupportsUnlimitedLevels(
                                      planet.id,
                                    )
                                        ? null
                                        : stageCount,
                                    itemBuilder: (context, index) {
                                      final stage = index + 1;
                                      final stars = state.stageStars[
                                              '${planet.id}_$stage'] ??
                                          0;
                                      final isUnlocked = state.isStageUnlocked(
                                        planet.id,
                                        stage,
                                      );

                                      return _LevelCard(
                                        planet: planet,
                                        stage: stage,
                                        stars: stars,
                                        isUnlocked: isUnlocked,
                                        primaryColor: primaryColor,
                                        secondaryColor: secondaryColor,
                                        onFeedback: isUnlocked
                                            ? FeedbackService.levelSelect
                                            : null,
                                        onTap: () {
                                          if (!isUnlocked) {
                                            FeedbackService.error();
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  state.isPlanetUnlocked(
                                                          planet.id)
                                                      ? 'Complete Stage ${stage - 1} first to unlock Stage $stage!'
                                                      : 'Complete all ${planetUnlockRequirement(planet.id - 1)} levels on the previous planet to unlock ${planet.name}.',
                                                ),
                                                duration:
                                                    const Duration(seconds: 1),
                                              ),
                                            );
                                            return;
                                          }

                                          navigator.push(
                                            MaterialPageRoute(
                                              builder: (_) => GameplayScreen(
                                                planet: planet,
                                                stage: stage,
                                                onNextPlanet: (nextPlanet) {
                                                  navigator.pushReplacement(
                                                    MaterialPageRoute<void>(
                                                      builder: (_) =>
                                                          LevelMapScreen(
                                                        planet: nextPlanet,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _PlanetLevelHeader extends StatelessWidget {
  final PlanetConfig planet;
  final int completedStages;
  final bool compact;
  final VoidCallback onBack;

  const _PlanetLevelHeader({
    required this.planet,
    required this.completedStages,
    required this.compact,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 9 : 12),
      decoration: BoxDecoration(
        color: const Color(0xCC101A35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: planet.glowColor.withValues(alpha: 0.48),
        ),
        boxShadow: [
          BoxShadow(
            color: planet.glowColor.withValues(alpha: 0.12),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        children: [
          ArcadeButton(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 11,
              vertical: compact ? 8 : 10,
            ),
            borderRadius: 15,
            borderColor: const Color(0xFF8FCBFF),
            onFeedback: FeedbackService.navigation,
            onTap: onBack,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_back_rounded, size: compact ? 16 : 18),
                SizedBox(width: compact ? 3 : 5),
                Text(
                  'Worlds',
                  style: TextStyle(
                    fontSize: compact ? 10 : 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: compact ? 7 : 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${planet.id}. ${planet.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: compact ? 14 : 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  planet.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: compact ? 9 : 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.royalGold,
                  ),
                ),
                Text(
                  'LEVEL SELECTION',
                  style: TextStyle(
                    fontSize: compact ? 7 : 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                    color: AppColors.mutedBlue,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: compact ? 7 : 10),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 10,
              vertical: compact ? 7 : 8,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF0B1026),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: planet.glowColor.withValues(alpha: 0.8),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: compact ? 13 : 15,
                  color: AppColors.success,
                ),
                const SizedBox(height: 2),
                Text(
                  '$completedStages/${planetUnlockRequirement(planet.id)}',
                  style: TextStyle(
                    fontSize: compact ? 10 : 12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.royalGold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanetProgress extends StatelessWidget {
  final int planetId;
  final int completedStages;
  final Color primaryColor;
  final bool compact;

  const _PlanetProgress({
    required this.planetId,
    required this.completedStages,
    required this.primaryColor,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 9 : 11,
      ),
      decoration: BoxDecoration(
        color: const Color(0x99101830),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.flag_rounded,
                size: compact ? 14 : 16,
                color: primaryColor,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'PLANET PROGRESS',
                  style: TextStyle(
                    fontSize: compact ? 9 : 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: AppColors.mutedBlue,
                  ),
                ),
              ),
              Text(
                '$completedStages / ${planetUnlockRequirement(planetId)} LEVELS',
                style: TextStyle(
                  fontSize: compact ? 9 : 10,
                  fontWeight: FontWeight.w900,
                  color: AppColors.cloudWhite,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 7 : 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (completedStages / planetUnlockRequirement(planetId))
                  .clamp(0.0, 1.0),
              minHeight: compact ? 5 : 6,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  final PlanetConfig planet;
  final int stage;
  final int stars;
  final bool isUnlocked;
  final Color primaryColor;
  final Color secondaryColor;
  final Future<void> Function()? onFeedback;
  final VoidCallback onTap;

  const _LevelCard({
    required this.planet,
    required this.stage,
    required this.stars,
    required this.isUnlocked,
    required this.primaryColor,
    required this.secondaryColor,
    this.onFeedback,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = stars > 0;

    return Semantics(
      button: true,
      label: isUnlocked
          ? 'Level $stage, ${stars > 0 ? '$stars stars, completed' : 'unlocked'}'
          : 'Level $stage, locked',
      child: ArcadeButton(
        padding: EdgeInsets.zero,
        borderRadius: 22,
        depth: 3,
        gradient: isUnlocked
            ? [primaryColor, secondaryColor]
            : const [Color(0xFF334155), Color(0xFF1E293B)],
        borderColor: isUnlocked
            ? Colors.white.withValues(alpha: 0.75)
            : Colors.white.withValues(alpha: 0.2),
        onFeedback: onFeedback,
        shadowColor: isUnlocked
            ? planet.glowColor.withValues(alpha: 0.3)
            : const Color(0xFF080D1C),
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              right: -14,
              top: -19,
              child: Icon(
                planet.emblem,
                size: 96,
                color: Colors.white.withValues(
                  alpha: isUnlocked ? 0.09 : 0.035,
                ),
              ),
            ),
            if (isCompleted)
              Positioned(
                top: 10,
                right: 10,
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 21,
                  color: AppColors.success.withValues(alpha: 0.95),
                ),
              ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: isUnlocked
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'LEVEL $stage',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(3, (index) {
                              return Icon(
                                Icons.star_rounded,
                                size: 19,
                                color: index < stars
                                    ? AppColors.royalGold
                                    : Colors.white.withValues(alpha: 0.3),
                              );
                            }),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isCompleted ? 'COMPLETED' : 'TAP TO PLAY',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.lock_rounded,
                            color: Colors.white70,
                            size: 25,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'LEVEL $stage',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Colors.white.withValues(alpha: 0.75),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'LOCKED',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                              color: Colors.white.withValues(alpha: 0.48),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
