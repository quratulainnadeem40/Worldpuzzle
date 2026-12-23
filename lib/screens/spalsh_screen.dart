import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/screens/home_screen.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/cosmic_ui.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final AnimationController _progressCtrl;
  late final AnimationController _orbitCtrl;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _boot();
  }

  Future<void> _boot() async {
    final progressAnimation = _progressCtrl.animateTo(
      0.85,
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeInOut,
    );

    await GameState.instance.init();
    await AudioManager.instance.initialize();
    unawaited(AudioManager.instance.playSplashMusic());
    unawaited(AudioManager.instance.playSplashVoice());

    await progressAnimation;
    if (!mounted) return;

    await _progressCtrl.animateTo(
      1.0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
    if (!mounted) return;

    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => const MainHubScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _progressCtrl.dispose();
    _orbitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CosmicBackground(
        accentColor: const Color(0xFF4F46E5),
        secondaryAccent: const Color(0xFF0284C7),
        starCount: 95,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ScaleTransition(
                scale: CurvedAnimation(
                  parent: _ctrl,
                  curve: Curves.easeOutBack,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _orbitCtrl,
                          builder: (_, __) {
                            return Transform.rotate(
                              angle: _orbitCtrl.value * math.pi * 2,
                              child: Container(
                                width: 220,
                                height: 220,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.crystalCyan
                                        .withValues(alpha: 0.22),
                                    width: 1.5,
                                  ),
                                  gradient: SweepGradient(
                                    colors: [
                                      Colors.transparent,
                                      AppColors.crystalCyan
                                          .withValues(alpha: 0.35),
                                      Colors.transparent,
                                      AppColors.royalGold
                                          .withValues(alpha: 0.25),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        Container(
                          width: 165,
                          height: 165,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.mysticPurple
                                    .withValues(alpha: 0.38),
                                blurRadius: 50,
                                spreadRadius: 12,
                              ),
                            ],
                          ),
                        ),
                        const WorldPuzzleLogoBanner(large: true),
                      ],
                    ),
                    const SizedBox(height: 36),
                    AnimatedBuilder(
                      animation: _progressCtrl,
                      builder: (context, _) {
                        final pct = (_progressCtrl.value * 100).round();
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 220,
                              height: 12,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A1330),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.crystalCyan
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor:
                                      _progressCtrl.value.clamp(0.04, 1.0),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          AppColors.crystalCyan,
                                          AppColors.royalGold,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Loading 8 Worlds • Offline Ready • $pct%',
                              style: const TextStyle(
                                color: AppColors.mutedBlue,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WorldPuzzleLogoBanner extends StatelessWidget {
  final bool large;

  const WorldPuzzleLogoBanner({super.key, this.large = false});

  @override
  Widget build(BuildContext context) {
    final titleSize = large ? 44.0 : 30.0;
    final subSize = large ? 36.0 : 24.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF59D),
              Color(0xFFFFCA28),
              Color(0xFFF59E0B),
            ],
          ).createShader(bounds),
          child: Text(
            'WORLD',
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.0,
              height: 0.94,
              color: Colors.white,
              shadows: const [
                Shadow(
                  color: Color(0xFF78350F),
                  offset: Offset(0, 4),
                  blurRadius: 0,
                ),
                Shadow(
                  color: Color(0x88F59E0B),
                  blurRadius: 16,
                ),
              ],
            ),
          ),
        ),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE0F7FA),
              Color(0xFF38BDF8),
              Color(0xFF1D4ED8),
            ],
          ).createShader(bounds),
          child: Text(
            'PUZZLE',
            style: TextStyle(
              fontSize: subSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.2,
              height: 0.98,
              color: Colors.white,
              shadows: const [
                Shadow(
                  color: Color(0xFF1E3A8A),
                  offset: Offset(0, 4),
                  blurRadius: 0,
                ),
                Shadow(
                  color: Color(0x8838BDF8),
                  blurRadius: 14,
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: large ? 8 : 5),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: large ? 16 : 12,
            vertical: large ? 4 : 3,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF1E2B58),
                Color(0xFF312E81),
                Color(0xFF1E2B58),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.royalGold.withValues(alpha: 0.85),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.royalGold.withValues(alpha: 0.22),
                blurRadius: 12,
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.star_rounded,
                  color: AppColors.royalGold,
                  size: 13,
                ),
                const SizedBox(width: 6),
                Text(
                  'Explore • Solve • Win',
                  style: TextStyle(
                    fontSize: large ? 12 : 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.star_rounded,
                  color: AppColors.royalGold,
                  size: 13,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
