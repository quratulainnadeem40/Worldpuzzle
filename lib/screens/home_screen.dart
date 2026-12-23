import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/games/block_blast/block_blast_entry.dart';
import 'package:world_puzzle/games/color_block_jam/color_block_jam_entry.dart';
import 'package:world_puzzle/games/game_2048/game_2048_entry.dart';
import 'package:world_puzzle/games/teatilt/teatilt_entry.dart';
import 'package:world_puzzle/games/water_sort/water_sort_entry.dart';
import 'package:world_puzzle/games/word_search/word_search_entry.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/model/hub_modal.dart';
import 'package:world_puzzle/screens/eight_planet_screen.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/screens/level_map_screen.dart';
import 'package:world_puzzle/screens/rewards_and_more_screen.dart'
    hide ShopModal;
import 'package:world_puzzle/service/app_route_observer.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/mascot_avatar.dart';
import 'package:world_puzzle/widgets/puzzle_hub_ui.dart';

class MainHubScreen extends StatefulWidget {
  const MainHubScreen({super.key});

  @override
  State<MainHubScreen> createState() => _MainHubScreenState();
}

class _MainHubScreenState extends State<MainHubScreen> with RouteAware {
  ModalRoute<dynamic>? _route;
  int _tabIndex = 0;
  HubCategory _homeCategory = HubCategory.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _offerResume());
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
    super.dispose();
  }

  Future<void> _offerResume() async {
    final state = GameState.instance;
    final progress = state.activeGameplay;
    if (!mounted || progress == null) return;

    final resume = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: ResumeGameModal(progress: progress),
      ),
    );
    if (!mounted || resume == null) return;

    final savedPlanetId = progress['planetId'] as int;
    final planet = kPlanets.firstWhere(
      (item) => item.id == savedPlanetId && state.isPlanetUnlocked(item.id),
      orElse: () => kPlanets.firstWhere(
        (item) => state.isPlanetUnlocked(item.id),
      ),
    );
    if (resume) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => GameplayScreen(
            planet: planet,
            stage: progress['stage'] as int,
          ),
        ),
      );
    } else {
      await state.clearGameplayProgress();
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LevelMapScreen(planet: planet),
        ),
      );
    }
  }

  void _openPlanetDestination(BuildContext context, PlanetConfig planet) {
    final state = GameState.instance;
    if (!state.isPlanetUnlocked(planet.id)) {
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

    state.selectPlanet(planet.id);
    final Widget destination = switch (planet.mechanic) {
      PuzzleMechanic.blockBlast => const BlockBlastEntryScreen(),
      PuzzleMechanic.teaTilt => const TeaTiltEntryScreen(),
      PuzzleMechanic.colorBlockJam => const ColorBlockJamEntryScreen(),
      PuzzleMechanic.waterSort => const WaterSortEntryScreen(),
      PuzzleMechanic.wordSearch => const WordSearchEntryScreen(),
      PuzzleMechanic.game2048 => const Game2048EntryScreen(),
    };
    Navigator.of(context).push(
      buildSmoothGameRoute(destination),
    );
  }

  String _dailyCountdownText() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final rem = midnight.difference(now);
    final h = rem.inHours.toString().padLeft(2, '0');
    final m = (rem.inMinutes % 60).toString().padLeft(2, '0');
    final s = (rem.inSeconds % 60).toString().padLeft(2, '0');
    return 'Ends in $h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        final featured = kPlanets.firstWhere(
          (p) => p.id == state.selectedPlanetId && state.isPlanetUnlocked(p.id),
          orElse: () => kPlanets.first,
        );

        return Scaffold(
          backgroundColor: HubPalette.bgTop,
          body: PuzzleHubBackdrop(
            child: IndexedStack(
              index: _tabIndex,
              children: [
                _buildHomeTab(context, state, featured),
                const EightPlanetsScreen(embedded: true),
                const RewardsAndMoreScreen(embedded: true),
                _ProfileTab(
                  state: state,
                  onShop: () => showHubModal(context, const ShopModal()),
                  onSettings: () =>
                      showHubModal(context, const SettingsModal()),
                  onAchievements: () =>
                      showHubModal(context, const AchievementsModal()),
                  onSuits: () => showDialog<void>(
                    context: context,
                    builder: (_) => const ExplorerSuitsModal(),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: PuzzleHubBottomNav(
            currentIndex: _tabIndex,
            notificationsCount: state.totalNotificationCount,
            onSelect: (index) {
              FeedbackService.navigation();
              setState(() => _tabIndex = index);
            },
          ),
        );
      },
    );
  }

  Widget _buildHomeTab(
    BuildContext context,
    GameState state,
    PlanetConfig featured,
  ) {
    final games = kPlanets
        .take(kLastProgressionPlanetId)
        .where((p) => p.matchesCategory(_homeCategory))
        .toList();

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row with Shared-Element Hero Logo
                      Row(
                        children: [
                          const Hero(
                            tag: 'puzzle-hub-logo',
                            child: Material(
                              type: MaterialType.transparency,
                              child: PuzzleHubLogoBadge(size: 40),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hi, ${state.playerName}! 👋',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: HubPalette.ink,
                                  ),
                                ),
                                const Text(
                                  'What will you solve today?',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: HubPalette.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Coin Pill -> opens Cosmic Shop
                          Material(
                            color: HubPalette.surface,
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                FeedbackService.navigation();
                                showHubModal(context, const ShopModal());
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: HubPalette.border),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x0B1E2952),
                                      blurRadius: 8,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.monetization_on_rounded,
                                      size: 17,
                                      color: HubPalette.gold,
                                    ),
                                    const SizedBox(width: 5),
                                    TweenAnimationBuilder<int>(
                                      tween: IntTween(
                                        begin: state.coins,
                                        end: state.coins,
                                      ),
                                      duration: const Duration(
                                        milliseconds: 260,
                                      ),
                                      builder: (_, val, __) => Text(
                                        '$val',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: HubPalette.ink,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 18,
                                      height: 18,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: HubPalette.indigo,
                                      ),
                                      child: const Icon(
                                        Icons.add_rounded,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Material(
                            color: HubPalette.surface,
                            shape: const CircleBorder(
                              side: BorderSide(color: HubPalette.border),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                FeedbackService.navigation();
                                showHubModal(context, const SettingsModal());
                              },
                              child: const SizedBox(
                                width: 38,
                                height: 38,
                                child: Icon(
                                  Icons.settings_outlined,
                                  size: 20,
                                  color: HubPalette.ink,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Daily Challenge Hero Banner with Curtain Rise
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 360),
                        curve: Curves.easeOutCubic,
                        builder: (context, t, child) => Opacity(
                          opacity: t,
                          child: Transform.translate(
                            offset: Offset(0, 16 * (1 - t)),
                            child: child,
                          ),
                        ),
                        child: _DailyChallengeHeroBanner(
                          countdownText: _dailyCountdownText(),
                          featuredName: featured.name,
                          onPlayNow: () {
                            FeedbackService.navigation();
                            _openPlanetDestination(context, featured);
                          },
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Category Filter Chips
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: HubCategory.values.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final cat = HubCategory.values[idx];
                            final selected = cat == _homeCategory;
                            return ChoiceChip(
                              label: Text(cat.label),
                              selected: selected,
                              showCheckmark: false,
                              onSelected: (_) {
                                FeedbackService.navigation();
                                setState(() => _homeCategory = cat);
                              },
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? Colors.white
                                    : HubPalette.inkMuted,
                              ),
                              backgroundColor: HubPalette.surface,
                              selectedColor: HubPalette.indigo,
                              side: BorderSide(
                                color: selected
                                    ? HubPalette.indigo
                                    : HubPalette.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section Header: Popular Games + See All >
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Popular Games',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: HubPalette.ink,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              FeedbackService.navigation();
                              setState(() => _tabIndex = 1);
                            },
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'See All',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: HubPalette.indigo,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: HubPalette.indigo,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),

              // Popular Games 2-column grid
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.crossAxisExtent >= 640;
                    final cols = wide ? 3 : 2;
                    final cardW =
                        (constraints.crossAxisExtent - (cols - 1) * 12) / cols;
                    final aspect = (cardW / (cardW * 0.88))
                        .clamp(0.95, 1.25)
                        .toDouble();

                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: aspect,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, idx) {
                          final planet = games[idx];
                          final unlocked = state.isPlanetUnlocked(planet.id);
                          final completed =
                              state.getPlanetCompletedStages(planet.id);
                          final target = planetUnlockRequirement(planet.id);
                          return PuzzleGameCard(
                            planet: planet,
                            title: planet.name,
                            unlocked: unlocked,
                            completedStages: completed,
                            targetStages: target,
                            onTap: () =>
                                _openPlanetDestination(context, planet),
                          );
                        },
                        childCount: games.length,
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
  }
}

class _DailyChallengeHeroBanner extends StatefulWidget {
  const _DailyChallengeHeroBanner({
    required this.countdownText,
    required this.featuredName,
    required this.onPlayNow,
  });

  final String countdownText;
  final String featuredName;
  final VoidCallback onPlayNow;

  @override
  State<_DailyChallengeHeroBanner> createState() =>
      _DailyChallengeHeroBannerState();
}

class _DailyChallengeHeroBannerState extends State<_DailyChallengeHeroBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final countdownText = widget.countdownText;
    final featuredName = widget.featuredName;
    final onPlayNow = widget.onPlayNow;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF5A4DF5),
            Color(0xFF7B3AED),
            Color(0xFF4338CA),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: HubPalette.indigo.withAlpha(75),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -6,
            top: -4,
            child: Icon(
              Icons.extension_rounded,
              size: 74,
              color: Colors.white.withAlpha(24),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(42),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.calendar_month_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Daily Challenge',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Featured: $featuredName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withAlpha(215),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(55),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  countdownText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: onPlayNow,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    HubPalette.amber,
                                    HubPalette.amberDeep,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(99),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        HubPalette.amberDeep.withAlpha(110),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Play Now',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 3),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 17,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedBuilder(
                animation: _floatCtrl,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, -4 * _floatCtrl.value),
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            HubPalette.gold.withAlpha(95),
                            HubPalette.amberDeep.withAlpha(55),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: HubPalette.gold.withAlpha(
                              (35 + _floatCtrl.value * 55).round(),
                            ),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                      child: child,
                    ),
                  );
                },
                child: const Icon(
                  Icons.emoji_events_rounded,
                  size: 32,
                  color: Color(0xFFFDE047),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({
    required this.state,
    required this.onShop,
    required this.onSettings,
    required this.onAchievements,
    required this.onSuits,
  });

  final GameState state;
  final VoidCallback onShop;
  final VoidCallback onSettings;
  final VoidCallback onAchievements;
  final VoidCallback onSuits;

  @override
  Widget build(BuildContext context) {
    final unlockedWorlds = kPlanets
        .take(kLastProgressionPlanetId)
        .where((p) => state.isPlanetUnlocked(p.id))
        .length;

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            children: [
              const Text(
                'Player Profile',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: HubPalette.ink,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: HubPalette.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: HubPalette.border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x101E2952),
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    AstronautAndRobotMascot(
                      suitIndex: state.equippedSuitIndex,
                      size: 68,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.playerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: HubPalette.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$unlockedWorlds / $kLastProgressionPlanetId Games Unlocked',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: HubPalette.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ProfileStatCard(
                      icon: Icons.monetization_on_rounded,
                      color: HubPalette.gold,
                      label: 'Coins',
                      value: '${state.coins}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ProfileStatCard(
                      icon: Icons.diamond_rounded,
                      color: const Color(0xFFA855F7),
                      label: 'Gems',
                      value: '${state.gems}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ProfileStatCard(
                      icon: Icons.star_rounded,
                      color: HubPalette.amberDeep,
                      label: 'Stars',
                      value: '${state.totalStars}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _ProfileMenuTile(
                icon: Icons.emoji_events_rounded,
                color: HubPalette.gold,
                title: 'Achievements',
                subtitle: 'Track milestones & claim coin rewards',
                onTap: onAchievements,
              ),
              const SizedBox(height: 10),
              _ProfileMenuTile(
                icon: Icons.auto_awesome_rounded,
                color: HubPalette.violet,
                title: 'Explorer Suits',
                subtitle: 'Customize your puzzle hub companion',
                onTap: onSuits,
              ),
              const SizedBox(height: 10),
              _ProfileMenuTile(
                icon: Icons.storefront_rounded,
                color: const Color(0xFF0EA5E9),
                title: 'Cosmic Shop',
                subtitle: 'Unlock suits, hints, and bundles',
                onTap: onShop,
              ),
              const SizedBox(height: 10),
              _ProfileMenuTile(
                icon: Icons.settings_rounded,
                color: HubPalette.indigo,
                title: 'Settings',
                subtitle: 'Audio, haptics, and player name',
                onTap: onSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  const _ProfileStatCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: HubPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HubPalette.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: HubPalette.ink,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: HubPalette.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HubPalette.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: HubPalette.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withAlpha(32),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: HubPalette.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: HubPalette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: HubPalette.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
