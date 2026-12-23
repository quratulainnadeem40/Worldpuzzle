import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/games/block_blast/block_blast_entry.dart';
import 'package:world_puzzle/games/color_block_jam/color_block_jam_entry.dart';
import 'package:world_puzzle/games/game_2048/game_2048_entry.dart';
import 'package:world_puzzle/games/teatilt/teatilt_entry.dart';
import 'package:world_puzzle/games/water_sort/water_sort_entry.dart';
import 'package:world_puzzle/games/word_search/word_search_entry.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/model/hub_modal.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';
import 'package:world_puzzle/widgets/planet_orb_3d.dart';

enum ExtrasTab { worlds, features, shop }

class WorldsAndExtrasScreen extends StatefulWidget {
  final ExtrasTab initialTab;

  const WorldsAndExtrasScreen({
    super.key,
    this.initialTab = ExtrasTab.worlds,
  });

  @override
  State<WorldsAndExtrasScreen> createState() => _WorldsAndExtrasScreenState();
}

class _WorldsAndExtrasScreenState extends State<WorldsAndExtrasScreen> {
  late ExtrasTab _selectedTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1A1446),
                  AppColors.midnightNavy,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Top Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    child: Row(
                      children: [
                        ArcadeButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          onTap: () => Navigator.of(context).pop(),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.arrow_back_rounded, size: 18),
                              SizedBox(width: 4),
                              Text(
                                'Home',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Worlds & Hub Features',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Text(
                          '🪙 ${state.coins}  💎 ${state.gems}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.royalGold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Segmented Switcher: six progression planets | Extras
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ArcadeButton(
                            gradient: _selectedTab == ExtrasTab.worlds
                                ? const [
                                    AppColors.mysticPurple,
                                    Color(0xFF4338CA),
                                  ]
                                : const [
                                    AppColors.deepSlate,
                                    AppColors.secondaryNavy,
                                  ],
                            onTap: () =>
                                setState(() => _selectedTab = ExtrasTab.worlds),
                            child: const Center(
                              child: Text(
                                'Eight Planets',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ArcadeButton(
                            gradient: _selectedTab == ExtrasTab.features
                                ? const [
                                    AppColors.mysticPurple,
                                    Color(0xFF4338CA),
                                  ]
                                : const [
                                    AppColors.deepSlate,
                                    AppColors.secondaryNavy,
                                  ],
                            onTap: () => setState(
                              () => _selectedTab = ExtrasTab.features,
                            ),
                            child: const Center(
                              child: Text(
                                'Features',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Tab Body
                  Expanded(
                    child: _selectedTab == ExtrasTab.worlds
                        ? _buildPlanetsGrid(context, state)
                        : _buildFeaturesGrid(context, state),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlanetsGrid(BuildContext context, GameState state) {
    return GridView.builder(
      padding: const EdgeInsets.all(14),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.05,
      ),
      itemCount: kLastProgressionPlanetId,
      itemBuilder: (context, idx) {
        final planet = kPlanets[idx];
        final isUnlocked = state.isPlanetUnlocked(planet.id);
        final isSelected = isUnlocked && state.selectedPlanetId == planet.id;
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.secondaryNavy.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? const Color(0xFF4ADE80) : Colors.white24,
              width: isSelected ? 2.4 : 1.4,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: PlanetOrb3D(
                planet: planet,
                completedStages: state.getPlanetCompletedStages(planet.id),
                isSelected: isSelected,
                isLocked: !isUnlocked,
                onTap: () {
                  if (!isUnlocked) {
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
                  state.selectPlanet(planet.id);
                  final Widget destination = switch (planet.mechanic) {
                    PuzzleMechanic.blockBlast => const BlockBlastEntryScreen(),
                    PuzzleMechanic.teaTilt => const TeaTiltEntryScreen(),
                    PuzzleMechanic.colorBlockJam =>
                      const ColorBlockJamEntryScreen(),
                    PuzzleMechanic.waterSort => const WaterSortEntryScreen(),
                    PuzzleMechanic.wordSearch => const WordSearchEntryScreen(),
                    PuzzleMechanic.game2048 => const Game2048EntryScreen(),
                  };
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => destination),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeaturesGrid(BuildContext context, GameState state) {
    final items = <_HubFeatureTile>[
      _HubFeatureTile(
        title: 'Achievements',
        subtitle: 'Unlock milestone coin rewards',
        icon: Icons.emoji_events_rounded,
        color: AppColors.royalGold,
        badge: state.achievementsNotificationCount,
        onTap: () => showHubModal(context, const AchievementsModal()),
      ),
      _HubFeatureTile(
        title: 'Rewards',
        subtitle: 'Claim gifts & star bonuses',
        icon: Icons.card_giftcard_rounded,
        color: const Color(0xFFFB7185),
        badge: state.rewardsNotificationCount,
        onTap: () => showHubModal(context, const RewardsModal()),
      ),
      _HubFeatureTile(
        title: 'Shop',
        subtitle: 'Hints & Astronaut Suits',
        icon: Icons.storefront_rounded,
        color: const Color(0xFF38BDF8),
        onTap: () => showHubModal(context, const ShopModal()),
      ),
      _HubFeatureTile(
        title: 'Daily Bonus',
        subtitle: 'Day ${state.dailyStreakDay} streak reward',
        icon: Icons.check_box_rounded,
        color: const Color(0xFF4ADE80),
        badge: state.dailyBonusNotificationCount,
        onTap: () => showHubModal(context, const DailyBonusModal()),
      ),
      _HubFeatureTile(
        title: 'Leaderboard',
        subtitle: 'Top cosmic explorers',
        icon: Icons.leaderboard_rounded,
        color: AppColors.royalGold,
        onTap: () => showHubModal(context, const LeaderboardModal()),
      ),
      _HubFeatureTile(
        title: 'Rate Us',
        subtitle: state.ratedApp ? 'Rated ✓' : 'Earn +100 Coins',
        icon: Icons.star_rounded,
        color: const Color(0xFFFACC15),
        onTap: () => showHubModal(context, const RateUsModal()),
      ),
      _HubFeatureTile(
        title: 'Exit',
        subtitle: 'Save & close World Puzzle',
        icon: Icons.exit_to_app_rounded,
        color: const Color(0xFF4ADE80),
        onTap: () => showHubModal(context, const ExitConfirmModal()),
      ),
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(14),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.25,
      ),
      itemCount: items.length,
      itemBuilder: (context, idx) {
        final item = items[idx];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ArcadeButton(
                padding: const EdgeInsets.all(12),
                borderRadius: 20,
                onTap: item.onTap,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.icon, color: item.color, size: 28),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.mutedBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (item.badge > 0)
              Positioned(
                right: 6,
                top: -4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    '${item.badge}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HubFeatureTile {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final int badge;
  final VoidCallback onTap;

  const _HubFeatureTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.badge = 0,
    required this.onTap,
  });
}
