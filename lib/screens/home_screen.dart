import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/model/hub_modal.dart';
import 'package:world_puzzle/screens/eight_planet_screen.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/screens/level_map_screen.dart';

import 'package:world_puzzle/screens/rewards_and_more_screen.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';
import 'package:world_puzzle/service/app_route_observer.dart';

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
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF02072C),
                  Color(0xFF06134A),
                  Color(0xFF080B35),
                  Color(0xFF020622),
                ],
                stops: [0, .38, .76, 1],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxHeight < 740;
                  final horizontal = constraints.maxWidth < 380 ? 10.0 : 14.0;

                  return Stack(
                    children: [
                      const Positioned.fill(
                        child: CustomPaint(
                          painter: _HubStarPainter(),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          8,
                          horizontal,
                          10,
                        ),
                        child: Column(
                          children: [
                            _TopHud(
                              state: state,
                              onSettings: () => showHubModal(
                                context,
                                const SettingsModal(),
                              ),
                            ),
                            SizedBox(height: compact ? 3 : 6),
                            const _WorldPuzzleLogo(),
                            SizedBox(height: compact ? 2 : 5),
                            Expanded(
                              child: _MainSpaceScene(
                                activePlanet: activePlanet,
                                completed: completed,
                                compact: compact,
                              ),
                            ),
                            SizedBox(height: compact ? 3 : 6),
                            _PlayButton(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => LevelMapScreen(
                                      planet: activePlanet,
                                    ),
                                  ),
                                );
                              },
                            ),
                            SizedBox(height: compact ? 5 : 8),
                            _BottomActions(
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

// ============================================================
// TOP HUD
// ============================================================

class _TopHud extends StatelessWidget {
  final GameState state;
  final VoidCallback onSettings;

  const _TopHud({
    required this.state,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tiny = constraints.maxWidth < 370;

        return Row(
          children: [
            Expanded(
              flex: 5,
              child: _ProfileChip(state: state),
            ),
            SizedBox(width: tiny ? 5 : 7),
            Expanded(
              flex: 3,
              child: _CurrencyChip(
                icon: Icons.monetization_on_rounded,
                value: state.coins,
                color: const Color(0xFFFFB51B),
              ),
            ),
            SizedBox(width: tiny ? 5 : 7),
            Expanded(
              flex: 3,
              child: _CurrencyChip(
                icon: Icons.diamond_rounded,
                value: state.gems,
                color: const Color(0xFFD94DFF),
              ),
            ),
            SizedBox(width: tiny ? 5 : 7),
            _NeonIconButton(
              onTap: onSettings,
              child: Icon(
                Icons.settings_rounded,
                color: Colors.white,
                size: tiny ? 24 : 28,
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

  const _ProfileChip({required this.state});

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
        height: 58,
        padding: const EdgeInsets.symmetric(
          horizontal: 7,
          vertical: 4,
        ),
        decoration: _neonDecoration(
          radius: 30,
          fill: const Color(0xFF091A4A),
          glow: const Color(0xFF00CFFF),
        ),
        child: Row(
          children: [
            // Updated Profile Avatar

            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF38BFFF),
                    Color(0xFF1746C9),
                  ],
                ),
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 27,
              ),
            ),

            const SizedBox(width: 6),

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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${activePlanet.name}  ·  Level $currentPlanetLevel',
                      maxLines: 1,
                      style: const TextStyle(
                        color: Color(0xFFFFD43B),
                        fontSize: 9,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 3,
                      backgroundColor: const Color(0xFF020817),
                      valueColor: const AlwaysStoppedAnimation(
                        Color(0xFFFFC21C),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 3),
          ],
        ),
      ),
    );
  }
}

class _CurrencyChip extends StatelessWidget {
  final IconData icon;
  final int value;
  final Color color;

  const _CurrencyChip({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 45,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: _neonDecoration(
        radius: 28,
        fill: const Color(0xFF091943),
        glow: const Color(0xFF00BFFF),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: color,
              size: 25,
              shadows: [
                Shadow(color: color, blurRadius: 9),
              ],
            ),
            const SizedBox(width: 3),
            Text(
              '$value',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 25,
              height: 25,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF08C94E),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFF00FF72),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Icon(
                Icons.add,
                color: Colors.white,
                size: 21,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NeonIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _NeonIconButton({
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        unawaited(FeedbackService.navigation());
        onTap();
      },
      child: Container(
        width: 48,
        height: 48,
        decoration: _neonDecoration(
          radius: 28,
          fill: const Color(0xFF0A1D50),
          glow: const Color(0xFF00CFFF),
        ),
        child: Center(child: child),
      ),
    );
  }
}

// ============================================================
// WORLD PUZZLE LOGO
// ============================================================

class _WorldPuzzleLogo extends StatelessWidget {
  const _WorldPuzzleLogo();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double logoWidth =
            constraints.maxWidth < 220 ? constraints.maxWidth : 220.0;

        final double textWidth = logoWidth - 24;

        return SizedBox(
          width: logoWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // MAIN ORANGE WORLD PUZZLE BOX
              Container(
                width: logoWidth,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFFB51B),
                      Color(0xFFFF8A00),
                      Color(0xFFE95B00),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(
                    color: const Color(0xFFFFE17A),
                    width: 2.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFFFF8A00),
                      blurRadius: 18,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: Color(0xFFFFC02B),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // WORLD
                    SizedBox(
                      width: textWidth,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'WORLD',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 32,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                            foreground: Paint()
                              ..shader = const LinearGradient(
                                colors: [
                                  Color(0xFFFFFF75),
                                  Color(0xFFFFB21C),
                                  Color(0xFFE95B00),
                                ],
                              ).createShader(
                                const Rect.fromLTWH(
                                  0,
                                  0,
                                  220,
                                  45,
                                ),
                              ),
                            shadows: const [
                              Shadow(
                                color: Color(0xFFFF9D00),
                                blurRadius: 12,
                              ),
                              Shadow(
                                color: Color(0xFF8A3000),
                                offset: Offset(2, 3),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // PUZZLE
                    SizedBox(
                      width: textWidth,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'PUZZLE',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 30,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                            foreground: Paint()
                              ..shader = const LinearGradient(
                                colors: [
                                  Color(0xFFB8F8FF),
                                  Color(0xFF24BFFF),
                                  Color(0xFF0753D7),
                                ],
                              ).createShader(
                                const Rect.fromLTWH(
                                  0,
                                  0,
                                  220,
                                  45,
                                ),
                              ),
                            shadows: const [
                              Shadow(
                                color: Color(0xFF00AFFF),
                                blurRadius: 12,
                              ),
                              Shadow(
                                color: Color(0xFF003A9D),
                                offset: Offset(2, 3),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 6),

              // EXPLORE BAR
              Container(
                width: logoWidth,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFFB51B),
                      Color(0xFFD94D00),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: const Color(0xFFFFE34D),
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFFFF8A00),
                      blurRadius: 13,
                    ),
                  ],
                ),
                child: SizedBox(
                  width: textWidth,
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '★  Explore · Solve · Win  ★',
                      maxLines: 1,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// MAIN SPACE SCENE - UPDATED LETTER POSITIONS
// ============================================================

class _MainSpaceScene extends StatelessWidget {
  final dynamic activePlanet;
  final int completed;
  final bool compact;

  const _MainSpaceScene({
    required this.activePlanet,
    required this.completed,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;

        final double letterSize = (w * .125).clamp(39.0, 49.0).toDouble();

        return Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned.fill(
              child: CustomPaint(
                painter: _SpaceBackdropPainter(),
              ),
            ),

            // DECORATIVE PLANETS
            Positioned(
              top: h * .025,
              left: 0,
              child: const _DecorPlanet(
                size: 62,
                color: Color(0xFF168BFF),
              ),
            ),

            Positioned(
              top: h * .025,
              right: 0,
              child: const _DecorPlanet(
                size: 53,
                color: Color(0xFFB84CFF),
                ring: true,
              ),
            ),

            // O - TOP LEFT
            Positioned(
              top: h * .24,
              left: w * .06,
              child: _LetterTile(
                letter: 'O',
                color: const Color(0xFF00CFFF),
                size: letterSize,
              ),
            ),

            // R - BOTTOM LEFT
            Positioned(
              top: h * .46,
              left: w * .08,
              child: _LetterTile(
                letter: 'R',
                color: const Color(0xFFFF9D19),
                size: letterSize,
              ),
            ),

            // L - BOTTOM RIGHT
            Positioned(
              top: h * .46,
              right: w * .08,
              child: _LetterTile(
                letter: 'L',
                color: const Color(0xFF37EFA0),
                size: letterSize,
              ),
            ),

            // D - TOP RIGHT
            Positioned(
              top: h * .24,
              right: w * .06,
              child: _LetterTile(
                letter: 'D',
                color: const Color(0xFFDB39FF),
                size: letterSize,
              ),
            ),

            // CENTER 3D PUZZLE WITH INTEGRATED W
            Positioned(
              top: h * .14,
              left: w * .24,
              right: w * .24,
              height: h * .45,
              child: _PuzzleHero(
                letterSize: letterSize,
              ),
            ),

            // ENERGY PLATFORM
            Positioned(
              left: w * .13,
              right: w * .13,
              top: h * .59,
              height: h * .14,
              child: const _EnergyPlatform(),
            ),

            // PLANET PROGRESS
            Positioned(
              left: 0,
              right: 0,
              bottom: h * .015,
              child: _PlanetProgressCard(
                planet: activePlanet,
                completed: completed,
              ),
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

  const _PuzzleHero({
    required this.letterSize,
  });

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

        final tiltY = sin(t * pi * 2) * .10;
        final tiltX = cos(t * pi * 2) * .055;
        final lift = sin(t * pi * 2) * 7;

        return Transform.translate(
          offset: Offset(0, lift),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .0018)
              ..rotateY(tiltY)
              ..rotateX(tiltX),
            child: child,
          ),
        );
      },
      child: Center(
        child: SizedBox(
          width: 180,
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const CustomPaint(
                size: Size(180, 190),
                painter: _PuzzlePiecePainter(),
              ),

              // W INSIDE THE 3D PUZZLE
              Transform.translate(
                offset: const Offset(2, 2),
                child: Text(
                  'W',
                  style: TextStyle(
                    fontSize: widget.letterSize * 1.05,
                    height: 1.0,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFFFFD52F),
                    shadows: const [
                      Shadow(
                        color: Color(0xFF04267A),
                        offset: Offset(1.5, 2),
                        blurRadius: 2,
                      ),
                      Shadow(
                        color: Color(0xFFFFB21C),
                        blurRadius: 10,
                      ),
                    ],
                  ),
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
// 3D PUZZLE PIECE PAINTER
// ============================================================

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

    // 3D SIDE DEPTH
    for (var depth = 12; depth >= 2; depth -= 2) {
      final side = path.shift(
        Offset(depth * .48, depth.toDouble()),
      );

      canvas.drawPath(
        side,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF020A42),
            const Color(0xFF0756C9),
            (12 - depth) / 12,
          )!
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(
      path.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0xFF03145C)
        ..style = PaintingStyle.fill,
    );

    // MAIN FACE
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFD8FFFF),
            Color(0xFF29CFFF),
            Color(0xFF0875F5),
            Color(0xFF062C9F),
          ],
          stops: [0, .22, .62, 1],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.fill,
    );

    // NEON EDGE
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF9DFBFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    canvas.drawPath(
      path.shift(const Offset(-2, -2)),
      Paint()
        ..color = Colors.white.withValues(alpha: .32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// ENERGY PLATFORM
// ============================================================

class _EnergyPlatform extends StatelessWidget {
  const _EnergyPlatform();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PlatformPainter(),
    );
  }
}

class _PlatformPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * .58),
      width: size.width * .88,
      height: size.height * .72,
    );

    canvas.drawOval(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF101A77),
            Color(0xFF020A35),
            Color(0xFF173DB5),
          ],
        ).createShader(rect),
    );

    canvas.drawOval(
      rect.deflate(7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFF12CFFF),
    );

    canvas.drawOval(
      rect.deflate(17),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF9A6BFF),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * .40),
        width: size.width * .40,
        height: size.height * .20,
      ),
      Paint()
        ..color = const Color(0xFFFFB72C)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          9,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// PLANET PROGRESS CARD
// ============================================================

class _PlanetProgressCard extends StatelessWidget {
  final dynamic planet;
  final int completed;

  const _PlanetProgressCard({
    required this.planet,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 9,
      ),
      decoration: _neonDecoration(
        radius: 23,
        fill: const Color(0xF0061A55),
        glow: const Color(0xFF00CFFF),
      ).copyWith(
        border: Border.all(
          color: const Color(0xFF27DFFF),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: planet.gradientColors,
              ),
              border: Border.all(
                color: const Color(0xFF8CEEFF),
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF00AFFF),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Icon(
              planet.emblem,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${planet.id}. ${planet.name} Planet',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  planet.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFBDEFFF),
                    fontSize: 11,
                    height: 1.05,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 7),
                Container(
                  height: 2,
                  color: const Color(0xFF159FEA),
                ),
                const SizedBox(height: 6),
                Text(
                  '★  Progress: $completed / ${planetUnlockRequirement(planet.id)} Stages',
                  style: const TextStyle(
                    color: Color(0xFFFFD52F),
                    fontSize: 11,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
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

// ============================================================
// ANIMATED PLAY BUTTON
// ============================================================

class _PlayButton extends StatefulWidget {
  final VoidCallback onTap;

  const _PlayButton({required this.onTap});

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
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _scale = Tween<double>(
      begin: 1,
      end: 1.035,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _glow = Tween<double>(
      begin: 10,
      end: 24,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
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
                    color: const Color(0xFF00FF58).withValues(alpha: .35),
                    blurRadius: _glow.value,
                    spreadRadius: 2,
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
          borderRadius: 38,
          depth: 7,
          padding: const EdgeInsets.symmetric(
            horizontal: 75,
            vertical: 10,
          ),
          onFeedback: FeedbackService.navigation,
          onTap: widget.onTap,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 39,
              ),
              SizedBox(width: 8),
              Text(
                'PLAY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  shadows: [
                    Shadow(
                      color: Color(0xFF087A22),
                      blurRadius: 8,
                    ),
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

  const _BottomActions({
    required this.onMap,
    required this.onRewards,
    required this.rewardsCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _BottomActionButton(
            label: '8 Worlds Map',
            icon: Icons.public_rounded,
            colors: const [
              Color(0xFF168BFF),
              Color(0xFF123A9D),
            ],
            border: const Color(0xFF51DFFF),
            onTap: onMap,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _BottomActionButton(
            label: 'Rewards & More',
            icon: Icons.card_giftcard_rounded,
            colors: const [
              Color(0xFFBD27FF),
              Color(0xFF6500C9),
            ],
            border: const Color(0xFFFF9BFF),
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

  const _BottomActionButton({
    required this.label,
    required this.icon,
    required this.colors,
    required this.border,
    required this.onTap,
    this.count = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ArcadeButton(
          padding: const EdgeInsets.symmetric(
            horizontal: 7,
            vertical: 12,
          ),
          borderRadius: 30,
          gradient: colors,
          borderColor: border,
          onFeedback: FeedbackService.navigation,
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: const Color(0xFF43EFFF),
                size: 23,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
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
            right: 0,
            top: -7,
            child: Container(
              key: const ValueKey('home-rewards-notification-badge'),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1.5),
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
// DECORATIVE PLANETS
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
              angle: -.35,
              child: Container(
                width: size * 1.4,
                height: size * .38,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFFCE8BFF),
                    width: 4,
                  ),
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFFB13CFF),
                      blurRadius: 9,
                    ),
                  ],
                ),
              ),
            ),
          Container(
            width: size * .78,
            height: size * .78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-.35, -.4),
                colors: [
                  Colors.white.withValues(alpha: .9),
                  color,
                  const Color(0xFF11145D),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: color,
                  blurRadius: 17,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ANIMATED WORLD LETTER TILES
// ============================================================

class _LetterTile extends StatefulWidget {
  final String letter;
  final Color color;
  final double size;

  const _LetterTile({
    required this.letter,
    required this.color,
    required this.size,
  });

  @override
  State<_LetterTile> createState() => _LetterTileState();
}

class _LetterTileState extends State<_LetterTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _float;
  late final Animation<double> _scale;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _float = Tween<double>(
      begin: -4,
      end: 5,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _scale = Tween<double>(
      begin: .96,
      end: 1.06,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _glow = Tween<double>(
      begin: 9,
      end: 20,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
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
        return Transform.translate(
          offset: Offset(0, _float.value),
          child: Transform.scale(
            scale: _scale.value,
            child: Container(
              width: widget.size,
              height: widget.size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    widget.color,
                    widget.color.withValues(alpha: .72),
                    widget.color.withValues(alpha: .32),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: .85),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: .65),
                    blurRadius: _glow.value,
                    spreadRadius: 2,
                  ),
                  BoxShadow(
                    color: widget.color.withValues(alpha: .25),
                    blurRadius: 25,
                  ),
                ],
              ),
              child: Text(
                widget.letter,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: widget.size * .58,
                  fontWeight: FontWeight.w900,
                  shadows: [
                    Shadow(
                      color: widget.color,
                      blurRadius: 12,
                    ),
                    const Shadow(
                      color: Colors.black54,
                      offset: Offset(2, 3),
                      blurRadius: 3,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// SPACE BACKGROUND PAINTER
// ============================================================

class _SpaceBackdropPainter extends CustomPainter {
  const _SpaceBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(42);
    final star = Paint();

    for (var i = 0; i < 48; i++) {
      final point = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );

      star.color = Colors.white.withValues(
        alpha: .25 + rng.nextDouble() * .65,
      );

      canvas.drawCircle(
        point,
        .5 + rng.nextDouble() * 1.3,
        star,
      );
    }

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF087DFF).withValues(alpha: .28),
          const Color(0xFF3010A0).withValues(alpha: .12),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(
            size.width * .5,
            size.height * .43,
          ),
          radius: size.width * .62,
        ),
      );

    canvas.drawRect(
      Offset.zero & size,
      glow,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// HUB STAR PAINTER
// ============================================================

class _HubStarPainter extends CustomPainter {
  const _HubStarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(108);
    final paint = Paint();

    for (int i = 0; i < 95; i++) {
      paint.color = Colors.white.withValues(
        alpha: .18 + rng.nextDouble() * .65,
      );

      final point = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );

      canvas.drawCircle(
        point,
        .5 + rng.nextDouble() * 1.4,
        paint,
      );
    }

    for (int i = 0; i < 12; i++) {
      final point = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );

      paint.color = const Color(0xFF42BFFF).withValues(alpha: .8);
      paint.strokeWidth = 1;

      canvas.drawLine(
        Offset(point.dx - 5, point.dy),
        Offset(point.dx + 5, point.dy),
        paint,
      );

      canvas.drawLine(
        Offset(point.dx, point.dy - 5),
        Offset(point.dx, point.dy + 5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// SHARED NEON DECORATION
// ============================================================

BoxDecoration _neonDecoration({
  required double radius,
  required Color fill,
  required Color glow,
}) {
  return BoxDecoration(
    color: fill,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: glow,
      width: 1.6,
    ),
    boxShadow: [
      BoxShadow(
        color: glow.withValues(alpha: .38),
        blurRadius: 13,
        spreadRadius: 1,
      ),
      BoxShadow(
        color: glow.withValues(alpha: .12),
        blurRadius: 24,
        spreadRadius: 2,
      ),
    ],
  );
}
