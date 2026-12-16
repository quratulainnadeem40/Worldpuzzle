import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/screens/home_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/service/audio_manager.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _ctrl;
  late AnimationController _progressCtrl;

  @override
  void initState() {
    super.initState();

    // Existing logo animation
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    // Loading progress animation
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _boot();
  }

  Future<void> _boot() async {
    // Start loading progress from 0% to 85%
    final progressAnimation = _progressCtrl.animateTo(
      0.85,
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeInOut,
    );

    // Initialize game data
    await GameState.instance.init();
    await AudioManager.instance.initialize();
    unawaited(AudioManager.instance.playSplashMusic());
    unawaited(AudioManager.instance.playSplashVoice());

    // Wait until initial progress animation finishes
    await progressAnimation;

    if (!mounted) return;

    // Complete remaining 15% (85% to 100%)
    await _progressCtrl.animateTo(
      1.0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );

    if (!mounted) return;

    // Briefly show completed progress before opening game
    await Future.delayed(const Duration(milliseconds: 250));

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.1,
            colors: [
              Color(0xFF2E1A6B),
              Color(0xFF10172F),
              Color(0xFF060918),
            ],
          ),
        ),
        child: Center(
          child: ScaleTransition(
            scale: CurvedAnimation(
              parent: _ctrl,
              curve: Curves.elasticOut,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const WorldPuzzleLogoBanner(large: true),
                const SizedBox(height: 28),
                SizedBox(
                  width: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedBuilder(
                      animation: _progressCtrl,
                      builder: (context, child) {
                        return LinearProgressIndicator(
                          value: _progressCtrl.value,
                          minHeight: 8,
                          backgroundColor: AppColors.deepSlate,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.royalGold,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Loading 8 Worlds • Offline Ready',
                  style: TextStyle(
                    color: AppColors.mutedBlue,
                    fontSize: 13,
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

class WorldPuzzleLogoBanner extends StatelessWidget {
  final bool large;

  const WorldPuzzleLogoBanner({super.key, this.large = false});

  @override
  Widget build(BuildContext context) {
    final titleSize = large ? 42.0 : 28.0;
    final subSize = large ? 36.0 : 24.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFEF08A),
              Color(0xFFF59E0B),
            ],
          ).createShader(bounds),
          child: Text(
            'WORLD',
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              height: 0.95,
              color: Colors.white,
              shadows: const [
                Shadow(
                  color: Color(0xFF78350F),
                  offset: Offset(0, 4),
                  blurRadius: 0,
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
              Color(0xFFBAE6FD),
              Color(0xFF2563EB),
            ],
          ).createShader(bounds),
          child: Text(
            'PUZZLE',
            style: TextStyle(
              fontSize: subSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              height: 0.95,
              color: Colors.white,
              shadows: const [
                Shadow(
                  color: Color(0xFF1E3A8A),
                  offset: Offset(0, 4),
                  blurRadius: 0,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                AppColors.woodDark,
                AppColors.woodLight,
                AppColors.woodDark,
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.royalGold,
              width: 1.5,
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.star_rounded,
                color: AppColors.royalGold,
                size: 14,
              ),
              SizedBox(width: 6),
              Text(
                'Explore • Solve • Win',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 6),
              Icon(
                Icons.star_rounded,
                color: AppColors.royalGold,
                size: 14,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
