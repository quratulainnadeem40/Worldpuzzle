import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/model/hub_modal.dart';
import 'package:world_puzzle/screens/spalsh_screen.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';

import '../../widgets/arcade_button.dart';
import '../../widgets/mascot_avatar.dart';
import '../../widgets/planet_orb_3d.dart';
import 'level_map_screen.dart';


class MainHubScreen extends StatelessWidget {
  const MainHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        final activePlanet =
            kPlanets.firstWhere((p) => p.id == state.selectedPlanetId);

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.2),
                radius: 1.25,
                colors: [
                  Color(0xFF3B1D8C),
                  Color(0xFF141E46),
                  Color(0xFF070B1E),
                ],
              ),
            ),
            child: SafeArea(
              child: Stack(
                children: [
                  // Background Starfield & Orbit Glow Painter
                  const Positioned.fill(child: CustomPaint(painter: _OrbitArcPainter())),

                  // Main Responsive Layout
                  Column(
                    children: [
                      // TOP BAR: Profile (Left) | Logo (Center) | Coins, Gems, Settings (Right)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildProfileChip(context, state),
                            const Spacer(),
                            const WorldPuzzleLogoBanner(),
                            const Spacer(),
                            _buildCurrencyAndSettings(context, state),
                          ],
                        ),
                      ),

                      // MIDDLE SECTION: Left Sidebar + 8-Planet Curved Map
                      Expanded(
                        child: Row(
                          children: [
                            // LEFT SIDEBAR BUTTONS
                            Padding(
                              padding: const EdgeInsets.only(left: 10),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SidebarActionBtn(
                                    icon: Icons.emoji_events_rounded,
                                    iconColor: AppColors.royalGold,
                                    label: 'Achievements',
                                    onTap: () => showHubModal(
                                        context, const AchievementsModal()),
                                  ),
                                  const SizedBox(height: 8),
                                  _SidebarActionBtn(
                                    icon: Icons.card_giftcard_rounded,
                                    iconColor: const Color(0xFFFB7185),
                                    label: 'Rewards',
                                    badgeCount: state.unclaimedRewardsCount,
                                    onTap: () => showHubModal(
                                        context, const RewardsModal()),
                                  ),
                                  const SizedBox(height: 8),
                                  _SidebarActionBtn(
                                    icon: Icons.storefront_rounded,
                                    iconColor: const Color(0xFF38BDF8),
                                    label: 'Shop',
                                    onTap: () =>
                                        showHubModal(context, const ShopModal()),
                                  ),
                                  const SizedBox(height: 8),
                                  _SidebarActionBtn(
                                    icon: Icons.check_box_rounded,
                                    iconColor: const Color(0xFF4ADE80),
                                    label: 'Daily Bonus',
                                    onTap: () => showHubModal(
                                        context, const DailyBonusModal()),
                                  ),
                                ],
                              ),
                            ),

                            // CENTER 8-PLANET 3D ORBIT GRID (Top 4 + Bottom 4)
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Row 1: 1. Earth, 2. Mars, 3. Ice Planet, 4. Desert
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: kPlanets.sublist(0, 4).map((p) {
                                        return PlanetOrb3D(
                                          planet: p,
                                          completedStages:
                                              state.getPlanetCompletedStages(p.id),
                                          isSelected:
                                              state.selectedPlanetId == p.id,
                                          onTap: () {
                                            state.selectPlanet(p.id);
                                            _openPlanetStages(context, p);
                                          },
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 10),
                                    // Row 2: 5. Magic, 6. Jungle, 7. Galaxy, 8. Crystal
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: kPlanets.sublist(4, 8).map((p) {
                                        return PlanetOrb3D(
                                          planet: p,
                                          completedStages:
                                              state.getPlanetCompletedStages(p.id),
                                          isSelected:
                                              state.selectedPlanetId == p.id,
                                          onTap: () {
                                            state.selectPlanet(p.id);
                                            _openPlanetStages(context, p);
                                          },
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // BOTTOM BAR: Astronaut & Robot | Big Green ▶ Play | Wooden Banner + 3 Circular Buttons
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            AstronautAndRobotMascot(
                                suitIndex: state.equippedSuitIndex),
                            const Spacer(),
                            // GIANT GREEN PLAY BUTTON
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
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
                                    horizontal: 30, vertical: 12),
                                onTap: () =>
                                    _openPlanetStages(context, activePlanet),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.play_arrow_rounded,
                                        color: Colors.white, size: 34),
                                    SizedBox(width: 4),
                                    Text(
                                      'Play',
                                      style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        shadows: [
                                          Shadow(
                                            color: Color(0xFF14532D),
                                            offset: Offset(0, 3),
                                            blurRadius: 0,
                                          )
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(),
                            // BOTTOM-RIGHT WOODEN BANNER + LEADERBOARD / RATE US / EXIT
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        AppColors.woodLight,
                                        AppColors.woodDark,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: AppColors.royalGold, width: 1.8),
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
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    _BottomCircleBtn(
                                      icon: Icons.leaderboard_rounded,
                                      iconColor: AppColors.royalGold,
                                      label: 'Leaderboard',
                                      onTap: () => showHubModal(
                                          context, const LeaderboardModal()),
                                    ),
                                    const SizedBox(width: 6),
                                    _BottomCircleBtn(
                                      icon: Icons.star_rounded,
                                      iconColor: const Color(0xFFFACC15),
                                      label: 'Rate Us',
                                      onTap: () => showHubModal(
                                          context, const RateUsModal()),
                                    ),
                                    const SizedBox(width: 6),
                                    _BottomCircleBtn(
                                      icon: Icons.exit_to_app_rounded,
                                      iconColor: const Color(0xFF4ADE80),
                                      label: 'Exit',
                                      onTap: () => showHubModal(
                                          context, const ExitConfirmModal()),
                                    ),
                                  ],
                                ),
                              ],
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
        );
      },
    );
  }

  void _openPlanetStages(BuildContext context, PlanetConfig planet) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LevelMapScreen(planet: planet)),
    );
  }

  Widget _buildProfileChip(BuildContext context, GameState state) {
    return GestureDetector(
      onTap: () {
        FeedbackService.tap();
        showHubModal(context, const ProfileEditModal());
      },
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1B42).withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF38BDF8), width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: Color(0xFF2563EB),
              child: Icon(Icons.face_retouching_natural,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.playerName,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white),
                ),
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: AppColors.royalGold, size: 13),
                    Text(
                      ' Lv. ${state.playerLevel}',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.royalGold),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                SizedBox(
                  width: 72,
                  height: 5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: state.levelProgress,
                      backgroundColor: Colors.black54,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.royalGold),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencyAndSettings(BuildContext context, GameState state) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CurrencyPill(
          icon: Icons.monetization_on_rounded,
          iconColor: AppColors.royalGold,
          amount: '${state.coins}',
          onPlus: () => showHubModal(context, const ShopModal()),
        ),
        const SizedBox(width: 6),
        _CurrencyPill(
          icon: Icons.diamond_rounded,
          iconColor: const Color(0xFFE879F9),
          amount: '${state.gems}',
          onPlus: () => showHubModal(context, const ShopModal()),
        ),
        const SizedBox(width: 6),
        ArcadeButton(
          padding: const EdgeInsets.all(8),
          borderRadius: 20,
          onTap: () => showHubModal(context, const SettingsModal()),
          child: const Icon(Icons.settings_rounded, color: Colors.white, size: 20),
        ),
      ],
    );
  }
}

class _CurrencyPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String amount;
  final VoidCallback onPlus;

  const _CurrencyPill({
    required this.icon,
    required this.iconColor,
    required this.amount,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 6, right: 3, top: 3, bottom: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1B42).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF3B82F6), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 4),
          Text(
            amount,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(width: 5),
          GestureDetector(
            onTap: () {
              FeedbackService.tap();
              onPlus();
            },
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Color(0xFF22C55E),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarActionBtn extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final int badgeCount;
  final VoidCallback onTap;

  const _SidebarActionBtn({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ArcadeButton(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          borderRadius: 18,
          onTap: onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: iconColor, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white),
              ),
            ],
          ),
        ),
        if (badgeCount > 0)
          Positioned(
            right: -4,
            top: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}

class _BottomCircleBtn extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _BottomCircleBtn({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ArcadeButton(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      borderRadius: 16,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
                fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _OrbitArcPainter extends CustomPainter {
  const _OrbitArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF38BDF8),
          Color(0xFFFACC15),
          Color(0xFFEC4899),
          Color(0xFF38BDF8),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final rect = Rect.fromCenter(
      center: Offset(size.width * 0.54, size.height * 0.46),
      width: size.width * 0.68,
      height: size.height * 0.36,
    );
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}