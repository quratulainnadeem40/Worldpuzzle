import 'dart:math';
import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/model/hub_modal.dart';
import 'package:world_puzzle/screens/level_map_screen.dart';
import 'package:world_puzzle/screens/spalsh_screen.dart';
import 'package:world_puzzle/screens/world_extra_s%20creen.dart';

import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';
import 'package:world_puzzle/widgets/mascot_avatar.dart';

class MainHubScreen extends StatelessWidget {
  const MainHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        final activePlanet = kPlanets.firstWhere(
          (p) => p.id == state.selectedPlanetId,
          orElse: () => kPlanets.first,
        );
        final completedInActive =
            state.getPlanetCompletedStages(activePlanet.id);

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1D144A),
                  Color(0xFF10193B),
                  Color(0xFF070C1F),
                ],
              ),
            ),
            child: SafeArea(
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: CustomPaint(painter: _HubStarPainter()),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    child: Column(
                      children: [
                        // 1. TOP BAR: Profile + Currencies + Settings
                        Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: _ProfileBadge(state: state),
                            ),
                            const SizedBox(width: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _CurrencyChip(
                                    icon: Icons.monetization_on_rounded,
                                    iconColor: AppColors.royalGold,
                                    value: '${state.coins}',
                                    onTap: () => _openExtras(
                                      context,
                                      initialTab: ExtrasTab.shop,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _CurrencyChip(
                                    icon: Icons.diamond_rounded,
                                    iconColor: const Color(0xFFE879F9),
                                    value: '${state.gems}',
                                    onTap: () => _openExtras(
                                      context,
                                      initialTab: ExtrasTab.shop,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  ArcadeButton(
                                    padding: const EdgeInsets.all(8),
                                    borderRadius: 16,
                                    onTap: () => showHubModal(
                                      context,
                                      const SettingsModal(),
                                    ),
                                    child: const Icon(
                                      Icons.settings_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        // 2. TITLE BANNER
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: WorldPuzzleLogoBanner(large: false),
                        ),

                        const SizedBox(height: 12),

                        // 3. FEATURED ACTIVE WORLD CARD (Clean, Spacious & Focused)
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      activePlanet.gradientColors.first
                                          .withValues(alpha: 0.24),
                                      AppColors.secondaryNavy
                                          .withValues(alpha: 0.92),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: activePlanet.glowColor
                                        .withValues(alpha: 0.75),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: activePlanet.glowColor
                                          .withValues(alpha: 0.22),
                                      blurRadius: 18,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 58,
                                          height: 58,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: RadialGradient(
                                              colors:
                                                  activePlanet.gradientColors,
                                            ),
                                            border: Border.all(
                                              color: Colors.white70,
                                              width: 2,
                                            ),
                                          ),
                                          child: Icon(
                                            activePlanet.emblem,
                                            color: Colors.white,
                                            size: 30,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${activePlanet.id}. ${activePlanet.name} Planet',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                activePlanet.subtitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.mutedBlue,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                'Progress: ★ $completedInActive / 8 Stages',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.royalGold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),

                                    // Mascot Preview Row
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: AstronautAndRobotMascot(
                                            suitIndex: state.equippedSuitIndex,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [
                                                AppColors.woodLight,
                                                AppColors.woodDark,
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: AppColors.royalGold,
                                              width: 1.4,
                                            ),
                                          ),
                                          child: const Column(
                                            children: [
                                              Text(
                                                '★ 8 Planets ★',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFFFEF08A),
                                                ),
                                              ),
                                              Text(
                                                '1 Amazing Adventure!',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // 4. PRIMARY ACTION: BIG GREEN PLAY BUTTON
                        Center(
                          child: ArcadeButton(
                            gradient: const [
                              AppColors.playGreenTop,
                              AppColors.playGreenBot,
                            ],
                            shadowColor: const Color(0xFF052E16),
                            borderColor: const Color(0xFFBBF7D0),
                            borderRadius: 34,
                            depth: 6,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 42,
                              vertical: 12,
                            ),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      LevelMapScreen(planet: activePlanet),
                                ),
                              );
                            },
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Play',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // 5. SECOND HOME PART NAVIGATION: 8 WORLDS & EXTRAS SCREEN
                        Row(
                          children: [
                            Expanded(
                              child: ArcadeButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                borderRadius: 18,
                                onTap: () => _openExtras(
                                  context,
                                  initialTab: ExtrasTab.worlds,
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.public_rounded,
                                      color: AppColors.crystalCyan,
                                      size: 20,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      '8 Worlds Map',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ArcadeButton(
                                gradient: const [
                                  Color(0xFF7657E8),
                                  Color(0xFF4C1D95),
                                ],
                                borderColor: const Color(0xFFC4B5FD),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                borderRadius: 18,
                                onTap: () => _openExtras(
                                  context,
                                  initialTab: ExtrasTab.features,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.grid_view_rounded,
                                      color: AppColors.royalGold,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 6),
                                    const Text(
                                      'Rewards & More',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                    if (state.unclaimedRewardsCount > 0) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '${state.unclaimedRewardsCount}',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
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
    );
  }

  void _openExtras(BuildContext context, {required ExtrasTab initialTab}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorldsAndExtrasScreen(initialTab: initialTab),
      ),
    );
  }
}

class _ProfileBadge extends StatelessWidget {
  final GameState state;
  const _ProfileBadge({required this.state});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FeedbackService.tap();
        showHubModal(context, const ProfileEditModal());
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1B42).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF38BDF8), width: 1.8),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: Color(0xFF2563EB),
              child: Icon(
                Icons.face_retouching_natural,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.playerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '★ Lv. ${state.playerLevel}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.royalGold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      value: state.levelProgress.clamp(0.0, 1.0),
                      backgroundColor: Colors.black54,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.royalGold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final VoidCallback onTap;

  const _CurrencyChip({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FeedbackService.tap();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1B42).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF3B82F6), width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 4),
            const CircleAvatar(
              radius: 7,
              backgroundColor: Color(0xFF22C55E),
              child: Icon(Icons.add, size: 11, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubStarPainter extends CustomPainter {
  const _HubStarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(108);
    final paint = Paint();
    for (int i = 0; i < 40; i++) {
      paint.color =
          Colors.white.withValues(alpha: 0.2 + rng.nextDouble() * 0.65);
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        0.9 + rng.nextDouble() * 1.8,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}