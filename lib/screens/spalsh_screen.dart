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
      duration: const Duration(milliseconds: 2100),
    );
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1850),
    );

    // Wait for first painted frame so cold-start jitter never skips opening draw.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _introCtrl.forward();
      _boot();
    });
  }

  Future<void> _boot() async {
    final progressAnimation = _progressCtrl.animateTo(
      0.88,
      duration: const Duration(milliseconds: 1850),
      curve: Curves.easeInOut,
    );

    await GameState.instance.init();
    await AudioManager.instance.initialize();
    unawaited(AudioManager.instance.playSplashMusic());
    unawaited(AudioManager.instance.playSplashVoice());

    await Future.wait([
      progressAnimation,
      _waitIntroComplete(),
    ]);
    if (!mounted) return;

    await _progressCtrl.animateTo(
      1.0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
    if (!mounted) return;

    await Future.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      buildSmoothGameRoute(
        const MainHubScreen(),
        duration: const Duration(milliseconds: 680),
      ),
    );
  }

  Future<void> _waitIntroComplete() async {
    if (_introCtrl.isCompleted) return;
    final c = Completer<void>();
    void listener(AnimationStatus status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        _introCtrl.removeStatusListener(listener);
        if (!c.isCompleted) c.complete();
      }
    }

    _introCtrl.addStatusListener(listener);
    await c.future;
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const titleText = 'Game Box';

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
                  // Stage 1 (0.00 -> 0.36): Glowing border stroke draws itself
                  final drawFrac = (t / 0.36).clamp(0.0, 1.0);
                  // Stage 2 (0.20 -> 0.64): Dramatic liquid wave fills badge
                  final fillFrac = ((t - 0.20) / 0.44).clamp(0.0, 1.0);
                  // Stage 3 (0.42 -> 0.88): Staggered 4-tile pop inside badge
                  final tiles = [
                    for (var i = 0; i < 4; i++)
                      Curves.easeOutBack.transform(
                        ((t - (0.42 + i * 0.08)) / 0.20).clamp(0.0, 1.0),
                      ),
                  ];
                  // Stage 4 (0.45 -> 0.88): Typewriter title + curtain reveal
                  final typeFrac = ((t - 0.45) / 0.40).clamp(0.0, 1.0);
                  final charCount = (titleText.length * typeFrac)
                      .ceil()
                      .clamp(0, titleText.length);
                  final showCursor = t >= 0.45 && t < 0.92;
                  final subReveal = Curves.easeOutCubic.transform(
                    ((t - 0.56) / 0.32).clamp(0.0, 1.0),
                  );
                  final pct = (_progressCtrl.value * 100).round();

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Shared-element Hero carries badge straight to Home header
                      Hero(
                        tag: 'puzzle-hub-logo',
                        flightShuttleBuilder: (
                          _,
                          animation,
                          __,
                          ___,
                          toHeroContext,
                        ) {
                          return ScaleTransition(
                            scale: Tween<double>(begin: 1.08, end: 1.0).animate(
                              CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutBack,
                              ),
                            ),
                            child: toHeroContext.widget,
                          );
                        },
                        child: Material(
                          type: MaterialType.transparency,
                          child: _SplashLiquidLogoBadge(
                            size: 116,
                            drawFraction: drawFrac,
                            fillFraction: fillFrac,
                            wavePhase: t * math.pi * 6,
                            tileScales: tiles,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        '${titleText.substring(0, charCount)}${showCursor ? '|' : ''}',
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
                          offset: Offset(0, 16 * (1 - subReveal)),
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
                        opacity: 0.35 + 0.65 * subReveal,
                        child: Transform.translate(
                          offset: Offset(0, 12 * (1 - subReveal)),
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
    required this.tileScales,
  });

  final double size;
  final double drawFraction;
  final double fillFraction;
  final double wavePhase;
  final List<double> tileScales;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    return Transform.scale(
      scale: 0.84 + 0.16 * Curves.easeOutBack.transform(drawFraction),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (fillFraction > 0.45)
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    BoxShadow(
                      color: HubPalette.indigo
                          .withAlpha(((fillFraction - 0.45) * 210).round()),
                      blurRadius: size * 0.34,
                      offset: Offset(0, size * 0.1),
                    ),
                  ],
                ),
              ),
            ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: CustomPaint(
                painter: _LiquidBadgePainter(
                  fillFraction: fillFraction,
                  wavePhase: wavePhase,
                ),
              ),
            ),
            CustomPaint(
              painter: PuzzleLogoMarkPainter(tileScales: tileScales),
            ),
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
    final rrect =
        RRect.fromRectAndRadius(rect.deflate(2.5), Radius.circular(radius));
    final fullPath = Path()..addRRect(rrect);

    final metrics = fullPath.computeMetrics().toList();
    final drawPath = Path();
    Offset? tip;
    for (final metric in metrics) {
      final len = metric.length * progress.clamp(0.0, 1.0);
      drawPath.addPath(metric.extractPath(0, len), Offset.zero);
      tip = metric.getTangentForOffset(len)?.position;
    }

    canvas.drawPath(
      drawPath,
      Paint()
        ..color = HubPalette.indigo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );

    if (tip != null && progress < 0.99) {
      canvas.drawCircle(
        tip,
        7.5,
        Paint()..color = HubPalette.violet.withAlpha(90),
      );
      canvas.drawCircle(
        tip,
        3.8,
        Paint()..color = Colors.white,
      );
    }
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
      final amp = math.sin(fillFraction * math.pi) * (size.height * 0.12);
      wavePath.moveTo(0, size.height);
      wavePath.lineTo(0, waterY);
      const steps = 28;
      for (var i = 0; i <= steps; i++) {
        final x = (size.width / steps) * i;
        final y =
            waterY + math.sin((x / size.width) * math.pi * 2.2 + wavePhase) * amp;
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
