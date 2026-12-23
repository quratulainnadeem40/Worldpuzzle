import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/games/block_blast/block_blast_entry.dart';
import 'package:world_puzzle/games/color_block_jam/color_block_jam_entry.dart';
import 'package:world_puzzle/games/teatilt/teatilt_entry.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/model/hub_modal.dart';
import 'package:world_puzzle/screens/eight_planet_screen.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/screens/level_map_screen.dart';
import 'package:world_puzzle/screens/rewards_and_more_screen.dart'
    hide ShopModal;
import 'package:world_puzzle/screens/spalsh_screen.dart';
import 'package:world_puzzle/service/app_route_observer.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';
import 'package:world_puzzle/widgets/cosmic_ui.dart';
import 'package:world_puzzle/widgets/mascot_avatar.dart';

class MainHubScreen extends StatefulWidget {
  const MainHubScreen({super.key});

  @override
  State<MainHubScreen> createState() => _MainHubScreenState();
}

class _MainHubScreenState extends State<MainHubScreen> with RouteAware {
  ModalRoute<dynamic>? _route;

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
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;

        final activePlanet = kPlanets.firstWhere(
          (p) => p.id == state.selectedPlanetId && state.isPlanetUnlocked(p.id),
          orElse: () => kPlanets.firstWhere(
            (planet) => state.isPlanetUnlocked(planet.id),
          ),
        );

        final completed = state.getPlanetCompletedStages(activePlanet.id);

        return Scaffold(
          body: CosmicBackground(
            accentColor: activePlanet.glowColor,
            secondaryAccent: const Color(0xFF4338CA),
            starSeed: 108,
            starCount: 95,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxHeight < 720;
                  final horizontal = constraints.maxWidth < 380 ? 10.0 : 16.0;

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          compact ? 6 : 10,
                          horizontal,
                          compact ? 8 : 12,
                        ),
                        child: Column(
                          children: [
                            _TopHud(
                              state: state,
                              compact: compact,
                              onShop: () {
                                FeedbackService.navigation();
                                showHubModal(context, const ShopModal());
                              },
                              onSettings: () => showHubModal(
                                context,
                                const SettingsModal(),
                              ),
                            ),
                            SizedBox(height: compact ? 6 : 10),
                            WorldPuzzleLogoBanner(large: !compact),
                            SizedBox(height: compact ? 4 : 8),
                            Expanded(
                              child: _MainSpaceScene(
                                activePlanet: activePlanet,
                                completed: completed,
                                compact: compact,
                                onOpenPlanet: () {
                                  FeedbackService.navigation();
                                  _openPlanetDestination(context, activePlanet);
                                },
                              ),
                            ),
                            SizedBox(height: compact ? 8 : 12),
                            _PlayButton(
                              compact: compact,
                              onTap: () =>
                                  _openPlanetDestination(context, activePlanet),
                            ),
                            SizedBox(height: compact ? 8 : 12),
                            _BottomActions(
                              compact: compact,
                              onMap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const EightPlanetsScreen(),
                                  ),
                                );
                              },
                              onRewards: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const RewardsAndMoreScreen(),
                                  ),
                                );
                              },
                              rewardsCount: state.totalNotificationCount,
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

// ============================================================
// TOP HUD
// ============================================================

class _TopHud extends StatelessWidget {
  final GameState state;
  final bool compact;
  final VoidCallback onShop;
  final VoidCallback onSettings;

  const _TopHud({
    required this.state,
    required this.compact,
    required this.onShop,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tiny = constraints.maxWidth < 365;

        return Row(
          children: [
            Expanded(
              flex: 6,
              child: _ProfileChip(state: state, compact: compact || tiny),
            ),
            SizedBox(width: tiny ? 5 : 8),
            Expanded(
              flex: 3,
              child: CosmicCurrencyPill(
                icon: Icons.monetization_on_rounded,
                value: state.coins,
                accentColor: AppColors.royalGold,
                showAddBadge: true,
                compact: tiny,
                onTap: onShop,
              ),
            ),
            SizedBox(width: tiny ? 5 : 7),
            Expanded(
              flex: 3,
              child: CosmicCurrencyPill(
                icon: Icons.diamond_rounded,
                value: state.gems,
                accentColor: const Color(0xFFD94DFF),
                showAddBadge: true,
                compact: tiny,
                onTap: onShop,
              ),
            ),
            SizedBox(width: tiny ? 5 : 7),
            _NeonIconButton(
              size: tiny ? 40 : 44,
              onTap: onSettings,
              child: Icon(
                Icons.settings_rounded,
                color: Colors.white,
                size: tiny ? 21 : 24,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileChip extends StatelessWidget {
  final GameState state;
  final bool compact;

  const _ProfileChip({required this.state, required this.compact});

  @override
  Widget build(BuildContext context) {
    final activePlanet = kPlanets.firstWhere(
      (planet) =>
          planet.id == state.selectedPlanetId &&
          state.isPlanetUnlocked(planet.id),
      orElse: () => kPlanets.firstWhere(
        (planet) => state.isPlanetUnlocked(planet.id),
        orElse: () => kPlanets.first,
      ),
    );
    final currentPlanetLevel = state.playerLevel;
    final progress = state.levelProgress.clamp(0.0, 1.0).toDouble();

    return GestureDetector(
      onTap: () {
        FeedbackService.navigation();
        showHubModal(context, const ProfileEditModal());
      },
      child: Container(
        height: compact ? 48 : 54,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF132A66),
              Color(0xFF0A163A),
            ],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: AppColors.crystalCyan.withValues(alpha: 0.65),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.crystalCyan.withValues(alpha: 0.2),
              blurRadius: 12,
              spreadRadius: -2,
            ),
          ],
        ),
        child: Row(
          children: [
            AstronautAndRobotMascot(
              suitIndex: state.equippedSuitIndex,
              size: compact ? 36 : 40,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      state.playerName,
                      maxLines: 1,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 11 : 12,
                        height: 1.05,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${activePlanet.name} · Lv.$currentPlanetLevel',
                      maxLines: 1,
                      style: const TextStyle(
                        color: AppColors.royalGold,
                        fontSize: 9.5,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 3.5,
                      backgroundColor: const Color(0xFF020817),
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.royalGold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

class _NeonIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  final double size;

  const _NeonIconButton({
    required this.onTap,
    required this.child,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        unawaited(FeedbackService.navigation());
        onTap();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A3A82),
              Color(0xFF0B1945),
            ],
          ),
          border: Border.all(
            color: AppColors.crystalCyan.withValues(alpha: 0.7),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.crystalCyan.withValues(alpha: 0.25),
              blurRadius: 12,
              spreadRadius: -2,
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}

// ============================================================
// MAIN SPACE SCENE
// ============================================================

class _MainSpaceScene extends StatelessWidget {
  final PlanetConfig activePlanet;
  final int completed;
  final bool compact;
  final VoidCallback onOpenPlanet;

  const _MainSpaceScene({
    required this.activePlanet,
    required this.completed,
    required this.compact,
    required this.onOpenPlanet,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        final double letterSize = (w * 0.115).clamp(36.0, 46.0).toDouble();
        final double heroHeight = (h * 0.56).clamp(130.0, 225.0);

        return Column(
          children: [
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Orbital arc halo behind centerpiece
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SpaceBackdropPainter(
                        accentColor: activePlanet.glowColor,
                      ),
                    ),
                  ),

                  // Decorative floating planets
                  Positioned(
                    top: h * 0.02,
                    left: 4,
                    child: _DecorPlanet(
                      size: compact ? 44 : 54,
                      color: const Color(0xFF22D3EE),
                    ),
                  ),
                  Positioned(
                    top: h * 0.02,
                    right: 4,
                    child: _DecorPlanet(
                      size: compact ? 40 : 48,
                      color: const Color(0xFFC084FC),
                      ring: true,
                    ),
                  ),

                  // Holographic energy pedestal
                  Positioned(
                    bottom: h * 0.03,
                    left: w * 0.16,
                    right: w * 0.16,
                    height: h * 0.18,
                    child: _EnergyPlatform(glowColor: activePlanet.glowColor),
                  ),

                  // Orbiting W-O-R-L-D letter gem-tiles
                  Positioned(
                    top: h * 0.14,
                    left: w * 0.08,
                    child: _LetterTile(
                      letter: 'O',
                      color: const Color(0xFF00CFFF),
                      size: letterSize,
                      phase: 0.2,
                    ),
                  ),
                  Positioned(
                    bottom: h * 0.14,
                    left: w * 0.11,
                    child: _LetterTile(
                      letter: 'R',
                      color: const Color(0xFFFF9D19),
                      size: letterSize,
                      phase: 0.5,
                    ),
                  ),
                  Positioned(
                    bottom: h * 0.14,
                    right: w * 0.11,
                    child: _LetterTile(
                      letter: 'L',
                      color: const Color(0xFF37EFA0),
                      size: letterSize,
                      phase: 0.8,
                    ),
                  ),
                  Positioned(
                    top: h * 0.14,
                    right: w * 0.08,
                    child: _LetterTile(
                      letter: 'D',
                      color: const Color(0xFFE879F9),
                      size: letterSize,
                      phase: 1.1,
                    ),
                  ),

                  // Center 3D Puzzle Piece Hero
                  SizedBox(
                    height: heroHeight,
                    child: _PuzzleHero(letterSize: letterSize),
                  ),
                ],
              ),
            ),
            SizedBox(height: compact ? 4 : 8),
            _PlanetProgressCard(
              planet: activePlanet,
              completed: completed,
              compact: compact,
              onTap: onOpenPlanet,
            ),
          ],
        );
      },
    );
  }
}

// ============================================================
// ANIMATED 3D PUZZLE HERO
// ============================================================

class _PuzzleHero extends StatefulWidget {
  final double letterSize;

  const _PuzzleHero({required this.letterSize});

  @override
  State<_PuzzleHero> createState() => _PuzzleHeroState();
}

class _PuzzleHeroState extends State<_PuzzleHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final tiltY = sin(t * pi * 2) * 0.09;
        final tiltX = cos(t * pi * 2) * 0.05;
        final lift = sin(t * pi * 2) * 6;

        return Transform.translate(
          offset: Offset(0, lift),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0018)
              ..rotateY(tiltY)
              ..rotateX(tiltX),
            child: child,
          ),
        );
      },
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 170,
            height: 178,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const CustomPaint(
                  size: Size(170, 178),
                  painter: _PuzzlePiecePainter(),
                ),
                Transform.translate(
                  offset: const Offset(2, 2),
                  child: Text(
                    'W',
                    style: TextStyle(
                      fontSize: widget.letterSize * 1.08,
                      height: 1.0,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFFFDE59),
                      shadows: const [
                        Shadow(
                          color: Color(0xFF04267A),
                          offset: Offset(1.5, 2.5),
                          blurRadius: 2,
                        ),
                        Shadow(
                          color: Color(0xFFFFB21C),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PuzzlePiecePainter extends CustomPainter {
  const _PuzzlePiecePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .22, size.height * .18)
      ..lineTo(size.width * .39, size.height * .18)
      ..cubicTo(
        size.width * .34,
        size.height * .02,
        size.width * .49,
        0,
        size.width * .55,
        size.height * .08,
      )
      ..cubicTo(
        size.width * .60,
        size.height * .13,
        size.width * .56,
        size.height * .18,
        size.width * .55,
        size.height * .18,
      )
      ..lineTo(size.width * .78, size.height * .18)
      ..lineTo(size.width * .78, size.height * .40)
      ..cubicTo(
        size.width * .98,
        size.height * .34,
        size.width,
        size.height * .51,
        size.width * .90,
        size.height * .55,
      )
      ..cubicTo(
        size.width * .85,
        size.height * .58,
        size.width * .80,
        size.height * .54,
        size.width * .78,
        size.height * .53,
      )
      ..lineTo(size.width * .78, size.height * .78)
      ..lineTo(size.width * .57, size.height * .78)
      ..cubicTo(
        size.width * .63,
        size.height * .98,
        size.width * .45,
        size.height,
        size.width * .41,
        size.height * .90,
      )
      ..cubicTo(
        size.width * .38,
        size.height * .85,
        size.width * .42,
        size.height * .80,
        size.width * .43,
        size.height * .78,
      )
      ..lineTo(size.width * .22, size.height * .78)
      ..lineTo(size.width * .22, size.height * .57)
      ..cubicTo(
        size.width * .02,
        size.height * .63,
        0,
        size.height * .45,
        size.width * .10,
        size.height * .41,
      )
      ..cubicTo(
        size.width * .15,
        size.height * .38,
        size.width * .20,
        size.height * .42,
        size.width * .22,
        size.height * .43,
      )
      ..close();

    for (var depth = 11; depth >= 2; depth -= 2) {
      final side = path.shift(Offset(depth * 0.44, depth.toDouble()));
      canvas.drawPath(
        side,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF030E48),
            const Color(0xFF085ED4),
            (11 - depth) / 11,
          )!
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE0FFFF),
            Color(0xFF38D4FF),
            Color(0xFF0A78F5),
            Color(0xFF0732AA),
          ],
          stops: [0, 0.22, 0.62, 1],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFA5F3FC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// ENERGY PLATFORM
// ============================================================

class _EnergyPlatform extends StatelessWidget {
  final Color glowColor;

  const _EnergyPlatform({required this.glowColor});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PlatformPainter(glowColor: glowColor),
    );
  }
}

class _PlatformPainter extends CustomPainter {
  final Color glowColor;

  const _PlatformPainter({required this.glowColor});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.58),
      width: size.width * 0.86,
      height: size.height * 0.68,
    );

    canvas.drawOval(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF101C78),
            Color(0xFF030B35),
            Color(0xFF1B45BE),
          ],
        ).createShader(rect),
    );

    canvas.drawOval(
      rect.deflate(6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF22D3EE),
    );

    canvas.drawOval(
      rect.deflate(15),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = glowColor.withValues(alpha: 0.75),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.44),
        width: size.width * 0.36,
        height: size.height * 0.22,
      ),
      Paint()
        ..color = const Color(0xFFFFCA45).withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
  }

  @override
  bool shouldRepaint(covariant _PlatformPainter oldDelegate) =>
      oldDelegate.glowColor != glowColor;
}

// ============================================================
// PLANET PROGRESS CARD
// ============================================================

class _PlanetProgressCard extends StatelessWidget {
  final PlanetConfig planet;
  final int completed;
  final bool compact;
  final VoidCallback onTap;

  const _PlanetProgressCard({
    required this.planet,
    required this.completed,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final target = planetUnlockRequirement(planet.id);
    final ratio = (completed / target).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: onTap,
      child: CosmicGlassCard(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 11 : 14,
          vertical: compact ? 9 : 11,
        ),
        borderRadius: 22,
        borderColor: planet.glowColor,
        glowColor: planet.glowColor,
        child: Row(
          children: [
            Container(
              width: compact ? 48 : 54,
              height: compact ? 48 : 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.35, -0.35),
                  colors: planet.gradientColors,
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.75),
                  width: 1.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: planet.glowColor.withValues(alpha: 0.55),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: Icon(
                planet.emblem,
                color: Colors.white,
                size: compact ? 26 : 30,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          planet.isStandaloneGame
                              ? '${planet.id}. ${planet.name}'
                              : '${planet.id}. ${planet.name} Planet',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 14 : 15.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black38,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.royalGold.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Text(
                          planet.isStandaloneGame
                              ? 'HOT GAME'
                              : '★ $completed/$target',
                          style: const TextStyle(
                            color: AppColors.royalGold,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    planet.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFBDEFFF),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: planet.isStandaloneGame ? 1.0 : ratio,
                      minHeight: 5,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        planet.gradientColors.first,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withValues(alpha: 0.75),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ANIMATED PLAY BUTTON
// ============================================================

class _PlayButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool compact;

  const _PlayButton({required this.onTap, required this.compact});

  @override
  State<_PlayButton> createState() => _PlayButtonState();
}

class _PlayButtonState extends State<_PlayButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);

    _scale = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _glow = Tween<double>(begin: 10, end: 22).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scale.value,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.38),
                    blurRadius: _glow.value,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: child,
            ),
          );
        },
        child: ArcadeButton(
          gradient: const [
            Color(0xFF72FF42),
            Color(0xFF16DC39),
            Color(0xFF008D2B),
          ],
          shadowColor: const Color(0xFF052E16),
          borderColor: const Color(0xFFCEFFAB),
          borderRadius: 36,
          depth: 6,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 58 : 74,
            vertical: widget.compact ? 8 : 11,
          ),
          onFeedback: FeedbackService.navigation,
          onTap: widget.onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: widget.compact ? 32 : 36,
              ),
              const SizedBox(width: 8),
              Text(
                'PLAY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: widget.compact ? 24 : 27,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.2,
                  shadows: const [
                    Shadow(color: Color(0xFF087A22), blurRadius: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// BOTTOM ACTIONS
// ============================================================

class _BottomActions extends StatelessWidget {
  final VoidCallback onMap;
  final VoidCallback onRewards;
  final int rewardsCount;
  final bool compact;

  const _BottomActions({
    required this.onMap,
    required this.onRewards,
    required this.rewardsCount,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _BottomActionButton(
            label: 'Games & Worlds',
            icon: Icons.public_rounded,
            colors: const [Color(0xFF2563EB), Color(0xFF172554)],
            border: const Color(0xFF60A5FA),
            compact: compact,
            onTap: onMap,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _BottomActionButton(
            label: 'Rewards & More',
            icon: Icons.card_giftcard_rounded,
            colors: const [Color(0xFF9333EA), Color(0xFF4C1D95)],
            border: const Color(0xFFE879F9),
            compact: compact,
            onTap: onRewards,
            count: rewardsCount,
          ),
        ),
      ],
    );
  }
}

class _BottomActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<Color> colors;
  final Color border;
  final VoidCallback onTap;
  final int count;
  final bool compact;

  const _BottomActionButton({
    required this.label,
    required this.icon,
    required this.colors,
    required this.border,
    required this.onTap,
    required this.compact,
    this.count = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ArcadeButton(
          padding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: compact ? 10 : 12,
          ),
          borderRadius: 24,
          gradient: colors,
          borderColor: border,
          onFeedback: FeedbackService.navigation,
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: const Color(0xFF67E8F9), size: 21),
              const SizedBox(width: 7),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (count > 0)
          Positioned(
            right: 2,
            top: -7,
            child: Container(
              key: const ValueKey('home-rewards-notification-badge'),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.6),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// DECORATIVE PLANETS & LETTERS
// ============================================================

class _DecorPlanet extends StatelessWidget {
  final double size;
  final Color color;
  final bool ring;

  const _DecorPlanet({
    required this.size,
    required this.color,
    this.ring = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.45,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (ring)
            Transform.rotate(
              angle: -0.35,
              child: Container(
                width: size * 1.4,
                height: size * 0.36,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFFD8B4FE),
                    width: 3.2,
                  ),
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.7),
                      blurRadius: 9,
                    ),
                  ],
                ),
              ),
            ),
          Container(
            width: size * 0.76,
            height: size * 0.76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.35, -0.4),
                colors: [
                  Colors.white.withValues(alpha: 0.9),
                  color,
                  const Color(0xFF0F172A),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.65),
                  blurRadius: 16,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LetterTile extends StatefulWidget {
  final String letter;
  final Color color;
  final double size;
  final double phase;

  const _LetterTile({
    required this.letter,
    required this.color,
    required this.size,
    this.phase = 0.0,
  });

  @override
  State<_LetterTile> createState() => _LetterTileState();
}

class _LetterTileState extends State<_LetterTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final wave = sin((_controller.value + widget.phase) * pi);
        return Transform.translate(
          offset: Offset(0, wave * 5),
          child: child,
        );
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              widget.color.withValues(alpha: 0.92),
              widget.color.withValues(alpha: 0.45),
              const Color(0xFF0B1437),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.8),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.52),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Text(
          widget.letter,
          style: TextStyle(
            color: Colors.white,
            fontSize: widget.size * 0.56,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(color: widget.color, blurRadius: 10),
              const Shadow(
                color: Colors.black54,
                offset: Offset(1.5, 2.5),
                blurRadius: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpaceBackdropPainter extends CustomPainter {
  final Color accentColor;

  const _SpaceBackdropPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.46);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.24),
          const Color(0xFF1E3A8A).withValues(alpha: 0.14),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: center, radius: size.width * 0.55),
      );
    canvas.drawRect(Offset.zero & size, glow);

    // Subtle orbital ring arcs around hero
    final orbitPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.crystalCyan.withValues(alpha: 0.20);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: size.width * 0.78,
        height: size.height * 0.62,
      ),
      orbitPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SpaceBackdropPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}
