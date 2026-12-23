import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/games/block_blast/block_blast_entry.dart';
import 'package:world_puzzle/games/color_block_jam/color_block_jam_entry.dart';
import 'package:world_puzzle/games/teatilt/teatilt_entry.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/level_map_screen.dart';
import 'package:world_puzzle/service/app_route_observer.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';
import 'package:world_puzzle/widgets/cosmic_ui.dart';
import 'package:world_puzzle/widgets/planet_orb_3d.dart';

class EightPlanetsScreen extends StatefulWidget {
  const EightPlanetsScreen({super.key});

  @override
  State<EightPlanetsScreen> createState() => _EightPlanetsScreenState();
}

class _EightPlanetsScreenState extends State<EightPlanetsScreen>
    with SingleTickerProviderStateMixin, RouteAware {
  late final AnimationController _controller;
  ModalRoute<dynamic>? _route;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != _route) {
      if (_route != null) appRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPush() {
    unawaited(AudioManager.instance.playHomeMusic());
    unawaited(AudioManager.instance.playHomeVoice());
  }

  @override
  void didPopNext() {
    unawaited(AudioManager.instance.playHomeMusic());
    unawaited(AudioManager.instance.playHomeVoice());
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _controller.dispose();
    super.dispose();
  }

  String _mechanicLabel(PuzzleMechanic mechanic) {
    return switch (mechanic) {
      PuzzleMechanic.blockBlast => 'TRENDING',
      PuzzleMechanic.teaTilt => 'TRENDING',
      PuzzleMechanic.colorBlockJam => 'TRENDING',
      PuzzleMechanic.math => 'MATH',
      PuzzleMechanic.symbols => 'RUNES',
      PuzzleMechanic.junglePath => 'PATH',
      PuzzleMechanic.galaxyNumber => 'SEQUENCE',
      PuzzleMechanic.crystalSlide => 'LIGHT',
    };
  }

  void _openPlanet(PlanetConfig planet, bool isUnlocked) {
    if (!isUnlocked) {
      FeedbackService.error();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Complete all ${planetUnlockRequirement(planet.id - 1)} levels on the previous planet to unlock ${planet.name}.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    GameState.instance.selectPlanet(planet.id);
    final Widget destination = switch (planet.mechanic) {
      PuzzleMechanic.blockBlast => const BlockBlastEntryScreen(),
      PuzzleMechanic.teaTilt => const TeaTiltEntryScreen(),
      PuzzleMechanic.colorBlockJam => const ColorBlockJamEntryScreen(),
      _ => LevelMapScreen(planet: planet),
    };
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([GameState.instance, _controller]),
      builder: (context, _) {
        final state = GameState.instance;
        final unlockedCount = kPlanets
            .take(kLastProgressionPlanetId)
            .where((p) => state.isPlanetUnlocked(p.id))
            .length;

        return Scaffold(
          backgroundColor: AppColors.spaceAbyss,
          body: CosmicBackground(
            accentColor: const Color(0xFF0284C7),
            secondaryAccent: const Color(0xFF7C3AED),
            starSeed: 77,
            starCount: 90,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 370;
                  final wide = constraints.maxWidth >= 720;
                  final crossAxisCount = wide ? 4 : 2;

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          compact ? 10 : 14,
                          compact ? 8 : 12,
                          compact ? 10 : 14,
                          compact ? 8 : 12,
                        ),
                        child: Column(
                          children: [
                            CosmicTopBar(
                              title: 'Games & Worlds',
                              subtitle:
                                  '$unlockedCount/$kLastProgressionPlanetId Unlocked',
                              compact: compact,
                              onBack: () {
                                FeedbackService.navigation();
                                Navigator.of(context).pop();
                              },
                              backLabel: 'Home',
                              trailing: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 8 : 10,
                                  vertical: compact ? 5 : 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF071130),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.royalGold
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      color: AppColors.royalGold,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${state.totalStars}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: compact ? 8 : 12),
                            Expanded(
                              child: GridView.builder(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                  horizontal: 2,
                                ),
                                physics: const BouncingScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: compact ? 10 : 12,
                                  mainAxisSpacing: compact ? 10 : 12,
                                  childAspectRatio: wide ? 0.92 : 0.94,
                                ),
                                itemCount: kLastProgressionPlanetId,
                                itemBuilder: (context, idx) {
                                  final planet = kPlanets[idx];
                                  final isUnlocked =
                                      state.isPlanetUnlocked(planet.id);
                                  final isSelected = isUnlocked &&
                                      state.selectedPlanetId == planet.id;
                                  final completed =
                                      state.getPlanetCompletedStages(planet.id);
                                  final target =
                                      planetUnlockRequirement(planet.id);
                                  final wave = math.sin(
                                    _controller.value * math.pi * 2 +
                                        idx * 0.85,
                                  );

                                  return CosmicGlassCard(
                                    padding: const EdgeInsets.fromLTRB(
                                      8,
                                      8,
                                      8,
                                      9,
                                    ),
                                    borderRadius: 22,
                                    borderWidth: isSelected ? 2.2 : 1.4,
                                    borderColor: !isUnlocked
                                        ? Colors.white24
                                        : isSelected
                                            ? AppColors.success
                                            : planet.glowColor,
                                    glowColor: !isUnlocked
                                        ? Colors.transparent
                                        : planet.glowColor,
                                    gradientColors: isUnlocked
                                        ? [
                                            Color.lerp(
                                              const Color(0xEB102254),
                                              planet.glowColor,
                                              0.14,
                                            )!,
                                            const Color(0xEC07102C),
                                          ]
                                        : const [
                                            Color(0xCC111933),
                                            Color(0xCC090E20),
                                          ],
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Flexible(
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black38,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  _mechanicLabel(
                                                      planet.mechanic),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 8.5,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 0.5,
                                                    color: isUnlocked
                                                        ? const Color(
                                                            0xFFBAE6FD)
                                                        : Colors.white38,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            if (isSelected) ...[
                                              const SizedBox(width: 4),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.success
                                                      .withValues(alpha: 0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: AppColors.success,
                                                    width: 1,
                                                  ),
                                                ),
                                                child: const Text(
                                                  'ACTIVE',
                                                  style: TextStyle(
                                                    fontSize: 8,
                                                    fontWeight: FontWeight.w900,
                                                    color: AppColors.success,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        Expanded(
                                          child: Center(
                                            child: Transform.translate(
                                              offset: Offset(0, wave * 3.0),
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: PlanetOrb3D(
                                                  planet: planet,
                                                  completedStages: completed,
                                                  isSelected: isSelected,
                                                  isLocked: !isUnlocked,
                                                  onTap: () => _openPlanet(
                                                    planet,
                                                    isUnlocked,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            value: !isUnlocked
                                                ? 0.0
                                                : planet.isStandaloneGame
                                                    ? 1.0
                                                    : (completed / target)
                                                        .clamp(0.0, 1.0),
                                            minHeight: 4.5,
                                            backgroundColor: Colors.white
                                                .withValues(alpha: 0.1),
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              isUnlocked
                                                  ? planet.gradientColors.first
                                                  : Colors.white24,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                            SizedBox(height: compact ? 8 : 10),
                            ArcadeButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 34,
                                vertical: 11,
                              ),
                              borderRadius: 24,
                              gradient: const [
                                Color(0xFF1E40AF),
                                Color(0xFF0F1F52),
                              ],
                              borderColor: AppColors.crystalCyan,
                              onFeedback: FeedbackService.navigation,
                              onTap: () => Navigator.of(context).pop(),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.home_rounded,
                                    color: AppColors.royalGold,
                                    size: 20,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Home',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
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
