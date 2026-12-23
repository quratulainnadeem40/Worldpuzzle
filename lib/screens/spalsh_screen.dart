import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/screens/home_screen.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/puzzle_hub_ui.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final AnimationController _progressCtrl;

  @override
  void initState() {
    super.initState();
    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..forward();
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _boot();
  }

  Future<void> _boot() async {
    final progressAnimation = _progressCtrl.animateTo(
      0.85,
      duration: const Duration(milliseconds: 1200),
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
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
    if (!mounted) return;

    await Future.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      buildSmoothGameRoute(
        const MainHubScreen(),
        duration: const Duration(milliseconds: 520),
      ),
    );
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const titleText = 'Puzzle Hub';

    return Scaffold(
      backgroundColor: HubPalette.bgTop,
      body: PuzzleHubBackdrop(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: AnimatedBuilder(
                animation: Listenable.merge([_introCtrl, _progressCtrl]),
                builder: (context, _) {
                  final t = _introCtrl.value;
                  // Stage 1 (0.00 -> 0.44): Stroke draws rounded logo outline
                  final drawFrac = (t / 0.44).clamp(0.0, 1.0);
                  // Stage 2 (0.24 -> 0.78): Liquid wave fills badge cleanly
                  final fillFrac = ((t - 0.24) / 0.54).clamp(0.0, 1.0);
                  // Stage 3 (0.34 -> 0.88): Title types in + subtitle/curtain rises
                  final typeFrac = ((t - 0.34) / 0.46).clamp(0.0, 1.0);
                  final charCount =
                      (titleText.length * typeFrac).ceil().clamp(0, titleText.length);
                  final subReveal = ((t - 0.55) / 0.35).clamp(0.0, 1.0);
                  final pct = (_progressCtrl.value * 100).round();

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Shared-element Hero carries badge straight to Home header
                      Hero(
                        tag: 'puzzle-hub-logo',
                        child: Material(
                          type: MaterialType.transparency,
                          child: _SplashLiquidLogoBadge(
                            size: 112,
                            drawFraction: drawFrac,
                            fillFraction: fillFrac,
                            wavePhase: t * math.pi * 4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      // Typewriter title reveal
                      Text(
                        titleText.substring(0, charCount),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: HubPalette.ink,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Opacity(
                        opacity: subReveal,
                        child: Transform.translate(
                          offset: Offset(0, 12 * (1 - subReveal)),
                          child: const Text(
                            'Multiple Puzzle Games Collection',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: HubPalette.inkMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),
                      Opacity(
                        opacity: 0.4 + 0.6 * subReveal,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 220,
                              height: 10,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: HubPalette.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: HubPalette.border),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor:
                                      _progressCtrl.value.clamp(0.05, 1.0),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          HubPalette.indigo,
                                          HubPalette.violet,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Loading Games • $pct%',
                              style: const TextStyle(
                                color: HubPalette.inkMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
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
        ),
      ),
    );
  }
}

class _SplashLiquidLogoBadge extends StatelessWidget {
  const _SplashLiquidLogoBadge({
    required this.size,
    required this.drawFraction,
    required this.fillFraction,
    required this.wavePhase,
  });

  final double size;
  final double drawFraction;
  final double fillFraction;
  final double wavePhase;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    return Transform.scale(
      scale: 0.88 + 0.12 * Curves.easeOutBack.transform(drawFraction),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Soft outer halo once filled
            if (fillFraction > 0.6)
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    BoxShadow(
                      color: HubPalette.indigo
                          .withAlpha(((fillFraction - 0.6) * 200).round()),
                      blurRadius: size * 0.3,
                      offset: Offset(0, size * 0.1),
                    ),
                  ],
                ),
              ),

            // Liquid fill clipped inside rounded square
            ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: CustomPaint(
                painter: _LiquidBadgePainter(
                  fillFraction: fillFraction,
                  wavePhase: wavePhase,
                ),
              ),
            ),

            // Interlocking puzzle emblem fades & pops in over liquid
            Opacity(
              opacity: ((fillFraction - 0.25) / 0.6).clamp(0.0, 1.0),
              child: Transform.scale(
                scale: 0.72 +
                    0.28 *
                        Curves.easeOutBack
                            .transform(((fillFraction - 0.2) / 0.8).clamp(0.0, 1.0)),
                child: CustomPaint(painter: PuzzleLogoMarkPainter()),
              ),
            ),

            // Animated border stroke draw ("02 Logo draw")
            CustomPaint(
              painter: _LogoOutlineDrawPainter(
                progress: drawFraction,
                radius: radius,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoOutlineDrawPainter extends CustomPainter {
  const _LogoOutlineDrawPainter({
    required this.progress,
    required this.radius,
  });

  final double progress;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(2), Radius.circular(radius));
    final fullPath = Path()..addRRect(rrect);

    final metrics = fullPath.computeMetrics().toList();
    final drawPath = Path();
    for (final metric in metrics) {
      drawPath.addPath(
        metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0)),
        Offset.zero,
      );
    }

    canvas.drawPath(
      drawPath,
      Paint()
        ..color = HubPalette.indigo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _LogoOutlineDrawPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _LiquidBadgePainter extends CustomPainter {
  const _LiquidBadgePainter({
    required this.fillFraction,
    required this.wavePhase,
  });

  final double fillFraction;
  final double wavePhase;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );
    if (fillFraction <= 0) return;

    final waterY = size.height * (1.0 - fillFraction);
    final wavePath = Path();
    if (fillFraction >= 0.995) {
      wavePath.addRect(Offset.zero & size);
    } else {
      final amp = math.sin(fillFraction * math.pi) * (size.height * 0.08);
      wavePath.moveTo(0, size.height);
      wavePath.lineTo(0, waterY);
      const steps = 24;
      for (var i = 0; i <= steps; i++) {
        final x = (size.width / steps) * i;
        final y =
            waterY + math.sin((x / size.width) * math.pi * 2 + wavePhase) * amp;
        wavePath.lineTo(x, y);
      }
      wavePath.lineTo(size.width, size.height);
      wavePath.close();
    }

    final gradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF5D50F7), Color(0xFF7D3BF2)],
    ).createShader(Offset.zero & size);

    canvas.drawPath(wavePath, Paint()..shader = gradient);
  }

  @override
  bool shouldRepaint(covariant _LiquidBadgePainter oldDelegate) =>
      oldDelegate.fillFraction != fillFraction ||
      oldDelegate.wavePhase != wavePhase;
}
