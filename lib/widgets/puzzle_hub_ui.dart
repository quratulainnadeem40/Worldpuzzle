import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/model/game_model.dart';

/// Shared light pastel arcade palette matching the Puzzle Hub design system.
class HubPalette {
  HubPalette._();

  static const Color bgTop = Color(0xFFF5F7FD);
  static const Color bgMid = Color(0xFFEEF2FB);
  static const Color bgBottom = Color(0xFFE7ECF8);
  static const Color surface = Colors.white;
  static const Color surfaceSoft = Color(0xFFF0F4FC);
  static const Color border = Color(0xFFE2E8F5);
  static const Color ink = Color(0xFF1A1E3B);
  static const Color inkMuted = Color(0xFF6B7490);
  static const Color indigo = Color(0xFF5346F3);
  static const Color indigoDark = Color(0xFF3E33C7);
  static const Color violet = Color(0xFF7B3AED);
  static const Color amber = Color(0xFFFF9B26);
  static const Color amberDeep = Color(0xFFF97316);
  static const Color gold = Color(0xFFFBBF24);
  static const Color emerald = Color(0xFF10B981);
  static const Color pink = Color(0xFFEC4899);
}

enum HubCategory {
  all('All'),
  trending('Trending'),
  logic('Logic'),
  word('Word'),
  number('Number');

  const HubCategory(this.label);
  final String label;
}

extension PlanetHubMeta on PlanetConfig {
  HubCategory get hubCategory => switch (mechanic) {
        PuzzleMechanic.blockBlast => HubCategory.trending,
        PuzzleMechanic.teaTilt => HubCategory.trending,
        PuzzleMechanic.colorBlockJam => HubCategory.logic,
        PuzzleMechanic.waterSort => HubCategory.trending,
        PuzzleMechanic.wordSearch => HubCategory.word,
        PuzzleMechanic.game2048 => HubCategory.number,
      };

  bool matchesCategory(HubCategory category) {
    if (category == HubCategory.all) return true;
    if (category == HubCategory.trending && isStandaloneGame) return true;
    return hubCategory == category;
  }

  String get shortTag => switch (mechanic) {
        PuzzleMechanic.blockBlast => 'Classic & Addictive',
        PuzzleMechanic.teaTilt => 'Balance & Dodge',
        PuzzleMechanic.colorBlockJam => 'Slide & Unjam',
        PuzzleMechanic.waterSort => 'Colorful Challenge',
        PuzzleMechanic.wordSearch => 'Find All Words',
        PuzzleMechanic.game2048 => 'Slide & Merge',
      };
}

/// Circular radial reveal clipper for screen & game transitions.
class CircularRevealClipper extends CustomClipper<Path> {
  const CircularRevealClipper({
    required this.fraction,
    this.centerAlignment = Alignment.center,
    this.origin,
  });

  final double fraction;
  final Alignment centerAlignment;
  final Offset? origin;

  @override
  Path getClip(Size size) {
    final center = origin ??
        Offset(
          size.width * (centerAlignment.x * 0.5 + 0.5),
          size.height * (centerAlignment.y * 0.5 + 0.5),
        );
    final corners = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    var maxRadius = 0.0;
    for (final c in corners) {
      final d = (c - center).distance;
      if (d > maxRadius) maxRadius = d;
    }
    return Path()
      ..addOval(
        Rect.fromCircle(
          center: center,
          radius: maxRadius * fraction.clamp(0.0, 1.0),
        ),
      );
  }

  @override
  bool shouldReclip(covariant CircularRevealClipper oldClipper) =>
      oldClipper.fraction != fraction || oldClipper.origin != origin;
}

/// Video-inspired Circular Reveal + Scale/Fade route for launching games & Hub.
Route<void> buildSmoothGameRoute(
  Widget page, {
  Offset? origin,
  Duration duration = const Duration(milliseconds: 460),
}) {
  return PageRouteBuilder<void>(
    transitionDuration: duration,
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeInOutCubic,
      );
      final frac = (0.04 + curved.value * 0.96).clamp(0.0, 1.0);
      return ClipPath(
        clipper: CircularRevealClipper(
          fraction: frac,
          origin: origin,
        ),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Soft pastel backdrop with gentle ambient curved accents.
class PuzzleHubBackdrop extends StatelessWidget {
  const PuzzleHubBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            HubPalette.bgTop,
            HubPalette.bgMid,
            HubPalette.bgBottom,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFDFD7FF).withAlpha(110),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -70,
            left: -50,
            child: IgnorePointer(
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFD5E9FF).withAlpha(120),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Gradient rounded-square icon featuring four interlocking puzzle tiles,
/// with optional ambient glossy sheen sweep.
class PuzzleHubLogoBadge extends StatefulWidget {
  const PuzzleHubLogoBadge({
    super.key,
    this.size = 44,
    this.animateSheen = false,
  });

  final double size;
  final bool animateSheen;

  @override
  State<PuzzleHubLogoBadge> createState() => _PuzzleHubLogoBadgeState();
}

class _PuzzleHubLogoBadgeState extends State<PuzzleHubLogoBadge>
    with SingleTickerProviderStateMixin {
  AnimationController? _sheenCtrl;

  @override
  void initState() {
    super.initState();
    if (widget.animateSheen) {
      _sheenCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3200),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _sheenCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final radius = size * 0.28;
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5D50F7), Color(0xFF7D3BF2)],
        ),
        boxShadow: [
          BoxShadow(
            color: HubPalette.indigo.withAlpha(80),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: PuzzleLogoMarkPainter()),
            if (_sheenCtrl != null)
              AnimatedBuilder(
                animation: _sheenCtrl!,
                builder: (context, _) {
                  final v = _sheenCtrl!.value;
                  if (v > 0.35) return const SizedBox.shrink();
                  final sweep = (v / 0.35) * 2.4 - 1.2;
                  return IgnorePointer(
                    child: FractionallySizedBox(
                      widthFactor: 0.45,
                      heightFactor: 1.5,
                      alignment: Alignment(sweep, 0),
                      child: Transform.rotate(
                        angle: 0.45,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withAlpha(0),
                                Colors.white.withAlpha(95),
                                Colors.white.withAlpha(0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
    return badge;
  }
}

class PuzzleLogoMarkPainter extends CustomPainter {
  PuzzleLogoMarkPainter({this.tileScales});

  /// Optional per-tile reveal progress (4 entries in 0..1) for staggered pop-in.
  final List<double>? tileScales;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final pad = s * 0.22;
    final half = (s - pad * 2) / 2;
    final r = Radius.circular(half * 0.26);

    final colors = [
      const Color(0xFF38BDF8), // top-left cyan
      const Color(0xFFFBBF24), // top-right gold
      const Color(0xFF34D399), // bottom-left emerald
      const Color(0xFFFB7185), // bottom-right coral
    ];
    final rects = [
      Rect.fromLTWH(pad, pad, half - 1, half - 1),
      Rect.fromLTWH(pad + half + 1, pad, half - 1, half - 1),
      Rect.fromLTWH(pad, pad + half + 1, half - 1, half - 1),
      Rect.fromLTWH(pad + half + 1, pad + half + 1, half - 1, half - 1),
    ];

    final center = Offset(s / 2, s / 2);
    final nubOffsets = [
      center.translate(0, -half * 0.48),
      center.translate(half * 0.48, 0),
      center.translate(-half * 0.48, 0),
      center.translate(0, half * 0.48),
    ];

    for (var i = 0; i < 4; i++) {
      final scale = tileScales != null ? tileScales![i].clamp(0.0, 1.25) : 1.0;
      if (scale <= 0.01) continue;
      canvas.save();
      if (scale != 1.0) {
        final pivot = rects[i].center;
        canvas.translate(pivot.dx, pivot.dy);
        canvas.scale(scale);
        canvas.translate(-pivot.dx, -pivot.dy);
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(rects[i], r),
        Paint()..color = colors[i],
      );
      canvas.drawCircle(
        nubOffsets[i],
        half * 0.24,
        Paint()..color = colors[i],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant PuzzleLogoMarkPainter oldDelegate) =>
      oldDelegate.tileScales != tileScales;
}

/// Custom-illustrated pastel preview artwork for each game / planet card
/// with smooth diagonal light-sheen motion so game cards feel alive.
class PuzzleGameArtwork extends StatefulWidget {
  const PuzzleGameArtwork({
    super.key,
    required this.planet,
    this.locked = false,
  });

  final PlanetConfig planet;
  final bool locked;

  @override
  State<PuzzleGameArtwork> createState() => _PuzzleGameArtworkState();
}

class _PuzzleGameArtworkState extends State<PuzzleGameArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sheenCtrl;

  @override
  void initState() {
    super.initState();
    _sheenCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _sheenCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final planet = widget.planet;
    final locked = widget.locked;
    final bgColors = switch (planet.mechanic) {
      PuzzleMechanic.blockBlast => const [Color(0xFFE0E7FF), Color(0xFFC7D2FE)],
      PuzzleMechanic.teaTilt => const [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
      PuzzleMechanic.colorBlockJam => const [Color(0xFFDCEAFE), Color(0xFFBFDBFE)],
      PuzzleMechanic.waterSort => const [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
      PuzzleMechanic.wordSearch => const [Color(0xFFEAF5EF), Color(0xFFCDE9DA)],
      PuzzleMechanic.game2048 => const [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: bgColors,
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _sheenCtrl,
            builder: (context, child) {
              final bob = math.sin(
                    _sheenCtrl.value * math.pi * 2 + planet.id * 0.9,
                  ) *
                  2.5;
              return Transform.translate(
                offset: Offset(0, bob),
                child: child,
              );
            },
            child: CustomPaint(
              painter: _GameArtworkPainter(mechanic: planet.mechanic),
            ),
          ),
          if (!locked)
            AnimatedBuilder(
              animation: _sheenCtrl,
              builder: (context, _) {
                final phase = (_sheenCtrl.value + planet.id * 0.14) % 1.0;
                if (phase > 0.28) return const SizedBox.shrink();
                final alignX = (phase / 0.28) * 3.0 - 1.5;
                return IgnorePointer(
                  child: Align(
                    alignment: Alignment(alignX, 0),
                    child: Transform.rotate(
                      angle: 0.35,
                      child: Container(
                        width: 34,
                        height: 180,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withAlpha(0),
                              Colors.white.withAlpha(90),
                              Colors.white.withAlpha(0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          if (locked)
            Container(
              color: const Color(0x991A1E3B),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_rounded, color: Colors.white, size: 22),
                    SizedBox(height: 3),
                    Text(
                      'LOCKED',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GameArtworkPainter extends CustomPainter {
  final PuzzleMechanic mechanic;

  const _GameArtworkPainter({required this.mechanic});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    switch (mechanic) {
      case PuzzleMechanic.blockBlast:
        final colors = [
          const Color(0xFF38BDF8),
          const Color(0xFF818CF8),
          const Color(0xFFF59E0B),
          const Color(0xFF10B981),
          const Color(0xFFF43F5E),
          const Color(0xFFA855F7),
        ];
        final s = math.min(w, h) * 0.23;
        final origin = Offset(cx - s * 1.5, cy - s);
        for (var r = 0; r < 2; r++) {
          for (var c = 0; c < 3; c++) {
            final rect = Rect.fromLTWH(
              origin.dx + c * (s + 3),
              origin.dy + r * (s + 3),
              s,
              s,
            );
            final col = colors[(r * 3 + c) % colors.length];
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect.shift(const Offset(0, 2.5)), const Radius.circular(4)),
              Paint()..color = Colors.black.withAlpha(35),
            );
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect, const Radius.circular(4)),
              Paint()..color = col,
            );
          }
        }

      case PuzzleMechanic.teaTilt:
        // Road ribbon + chai cup badge
        final road = Rect.fromCenter(
          center: Offset(cx, cy + h * 0.16),
          width: w * 0.72,
          height: h * 0.22,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(road, const Radius.circular(8)),
          Paint()..color = const Color(0xFF78350F),
        );
        final cup = Rect.fromCenter(
          center: Offset(cx, cy - h * 0.08),
          width: h * 0.38,
          height: h * 0.34,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(cup, const Radius.circular(7)),
          Paint()..color = const Color(0xFFF59E0B),
        );
        canvas.drawCircle(
          Offset(cx - h * 0.28, cy + h * 0.1),
          h * 0.11,
          Paint()..color = const Color(0xFF1E293B),
        );
        canvas.drawCircle(
          Offset(cx + h * 0.28, cy + h * 0.1),
          h * 0.11,
          Paint()..color = const Color(0xFF1E293B),
        );

      case PuzzleMechanic.colorBlockJam:
        // Molded frame + 2 LEGO-studded blocks
        final frame = Rect.fromCenter(
          center: Offset(cx, cy),
          width: w * 0.56,
          height: h * 0.72,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(frame, const Radius.circular(8)),
          Paint()..color = const Color(0xFF353E5C),
        );
        final b1 = Rect.fromLTWH(frame.left + 6, frame.top + 6, frame.width * 0.44, frame.height * 0.44);
        final b2 = Rect.fromLTWH(frame.center.dx + 2, frame.center.dy - 2, frame.width * 0.44, frame.height * 0.44);
        for (final (rect, color) in [
          (b1, const Color(0xFFDF2929)),
          (b2, const Color(0xFF1995E8)),
        ]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(5)),
            Paint()..color = color,
          );
          canvas.drawCircle(
            rect.center + const Offset(-4, -3),
            2.2,
            Paint()..color = Colors.white.withAlpha(110),
          );
          canvas.drawCircle(
            rect.center + const Offset(4, -3),
            2.2,
            Paint()..color = Colors.white.withAlpha(110),
          );
          canvas.drawCircle(
            rect.center + const Offset(-4, 4),
            2.2,
            Paint()..color = Colors.white.withAlpha(110),
          );
          canvas.drawCircle(
            rect.center + const Offset(4, 4),
            2.2,
            Paint()..color = Colors.white.withAlpha(110),
          );
        }

      case PuzzleMechanic.waterSort:
        final tubeW = math.min(w, h) * 0.16;
        final tubeH = math.min(w, h) * 0.62;
        final tubeColors = [
          [const Color(0xFF06B6D4), const Color(0xFF3B82F6)],
          [const Color(0xFF10B981), const Color(0xFFFACC15)],
          [const Color(0xFFEC4899), const Color(0xFF8B5CF6)],
        ];
        for (var i = 0; i < 3; i++) {
          final tubeRect = Rect.fromCenter(
            center: Offset(cx + (i - 1) * (tubeW + 8), cy + 2),
            width: tubeW,
            height: tubeH,
          );
          final rr = RRect.fromRectAndCorners(
            tubeRect,
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
            bottomLeft: Radius.circular(tubeW * 0.5),
            bottomRight: Radius.circular(tubeW * 0.5),
          );
          canvas.drawRRect(rr, Paint()..color = Colors.white.withAlpha(210));
          final topBand = Rect.fromLTWH(
            tubeRect.left + 2,
            tubeRect.top + tubeH * 0.34,
            tubeW - 4,
            tubeH * 0.28,
          );
          final botBand = Rect.fromLTWH(
            tubeRect.left + 2,
            tubeRect.top + tubeH * 0.62,
            tubeW - 4,
            tubeH * 0.34,
          );
          canvas.drawRect(topBand, Paint()..color = tubeColors[i][0]);
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              botBand,
              bottomLeft: Radius.circular(tubeW * 0.45),
              bottomRight: Radius.circular(tubeW * 0.45),
            ),
            Paint()..color = tubeColors[i][1],
          );
          canvas.drawRRect(
            rr,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = const Color(0xFF64748B),
          );
        }

      case PuzzleMechanic.wordSearch:
        final cardW = w * 0.68;
        final cardH = h * 0.72;
        final paper = Rect.fromCenter(center: Offset(cx, cy), width: cardW, height: cardH);
        canvas.drawRRect(
          RRect.fromRectAndRadius(paper, const Radius.circular(8)),
          Paint()..color = Colors.white,
        );
        const letters = ['W', 'O', 'R', 'D'];
        final step = cardW / 4.4;
        final capsule = Rect.fromCenter(
          center: Offset(cx, cy),
          width: step * 3.8,
          height: step * 0.88,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(capsule, const Radius.circular(99)),
          Paint()..color = const Color(0xFF10B981).withAlpha(65),
        );
        for (var i = 0; i < letters.length; i++) {
          final tp = TextPainter(
            text: TextSpan(
              text: letters[i],
              style: TextStyle(
                fontSize: step * 0.56,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF1E293B),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          final x = cx + (i - 1.5) * step * 0.88;
          tp.paint(canvas, Offset(x - tp.width / 2, cy - tp.height / 2));
        }
        canvas.drawCircle(
          Offset(cx + cardW * 0.28, cy + cardH * 0.22),
          step * 0.52,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = const Color(0xFF2E7D5B),
        );

      case PuzzleMechanic.game2048:
        final tileW = math.min(w, h) * 0.22;
        const digits = ['2', '0', '4', '8'];
        const tileColors = [
          Color(0xFFF59E0B),
          Color(0xFFF97316),
          Color(0xFFFB7185),
          Color(0xFFEDC22E),
        ];
        final startX = cx - (tileW * 2 + 6);
        for (var i = 0; i < 4; i++) {
          final rect = Rect.fromLTWH(
            startX + i * (tileW + 4),
            cy - tileW * 0.5,
            tileW,
            tileW,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect.shift(const Offset(0, 2)), const Radius.circular(5)),
            Paint()..color = Colors.black.withAlpha(28),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(5)),
            Paint()..color = tileColors[i],
          );
          final tp = TextPainter(
            text: TextSpan(
              text: digits[i],
              style: TextStyle(
                fontSize: tileW * 0.56,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, rect.center - Offset(tp.width / 2, tp.height / 2));
        }
    }
  }

  @override
  bool shouldRepaint(covariant _GameArtworkPainter oldDelegate) =>
      oldDelegate.mechanic != mechanic;
}

/// Circular button with bold ink outline, hard offset shadow, and press-down feel.
class NeoCircleIconButton extends StatefulWidget {
  const NeoCircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.active = false,
    this.size = 40,
    this.showDot = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  final double size;
  final bool showDot;

  @override
  State<NeoCircleIconButton> createState() => _NeoCircleIconButtonState();
}

class _NeoCircleIconButtonState extends State<NeoCircleIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(
          _pressed ? 1.5 : 0.0,
          _pressed ? 2.0 : 0.0,
          0.0,
        ),
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.active ? HubPalette.indigo : HubPalette.surface,
          border: Border.all(color: HubPalette.ink, width: 1.8),
          boxShadow: [
            if (!_pressed)
              const BoxShadow(
                color: HubPalette.ink,
                offset: Offset(2, 2.5),
              ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              widget.icon,
              size: widget.size * 0.5,
              color: widget.active ? Colors.white : HubPalette.ink,
            ),
            if (widget.showDot)
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: HubPalette.amber,
                    shape: BoxShape.circle,
                    border: Border.all(color: HubPalette.ink, width: 1.2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Rounded-square pastel icon badge with crisp ink border and offset shadow.
class NeoBadgeSquare extends StatelessWidget {
  const NeoBadgeSquare({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
    this.radius = 11,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tint = Color.lerp(color, Colors.white, 0.55) ?? color.withAlpha(90);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: HubPalette.ink, width: 1.6),
        boxShadow: const [
          BoxShadow(
            color: HubPalette.ink,
            offset: Offset(1.5, 2),
          ),
        ],
      ),
      child: Icon(icon, color: HubPalette.ink, size: size * 0.52),
    );
  }
}

/// Crisp neo-tactile filter pill with optional count badge.
class NeoCategoryPill extends StatefulWidget {
  const NeoCategoryPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  State<NeoCategoryPill> createState() => _NeoCategoryPillState();
}

class _NeoCategoryPillState extends State<NeoCategoryPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        transform: Matrix4.translationValues(
          _pressed ? 1.2 : 0.0,
          _pressed ? 1.8 : 0.0,
          0.0,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: widget.count != null ? 12 : 14,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: widget.selected ? HubPalette.ink : HubPalette.surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: HubPalette.ink, width: 1.6),
          boxShadow: [
            if (!_pressed)
              const BoxShadow(
                color: HubPalette.ink,
                offset: Offset(1.5, 2),
              ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: widget.selected ? Colors.white : HubPalette.ink,
              ),
            ),
            if (widget.count != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: widget.selected
                      ? HubPalette.emerald
                      : HubPalette.surfaceSoft,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: HubPalette.ink,
                    width: 1.2,
                  ),
                ),
                child: Text(
                  '${widget.count}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: HubPalette.ink,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Clean white game card matching the Puzzle Hub reference grid cards
/// with neo-tactile border, hard offset shadow, and visible entrance cascade.
class PuzzleGameCard extends StatefulWidget {
  const PuzzleGameCard({
    super.key,
    required this.planet,
    required this.title,
    required this.unlocked,
    required this.completedStages,
    required this.targetStages,
    required this.onTap,
    this.onTapWithOrigin,
    this.showDetailedProgress = false,
  });

  final PlanetConfig planet;
  final String title;
  final bool unlocked;
  final int completedStages;
  final int targetStages;
  final VoidCallback onTap;
  final ValueChanged<Offset>? onTapWithOrigin;
  final bool showDetailedProgress;

  @override
  State<PuzzleGameCard> createState() => _PuzzleGameCardState();
}

class _PuzzleGameCardState extends State<PuzzleGameCard> {
  bool _pressed = false;
  Offset? _lastTapGlobal;

  @override
  Widget build(BuildContext context) {
    final planet = widget.planet;
    final unlocked = widget.unlocked;
    final completedStages = widget.completedStages;
    final targetStages = widget.targetStages;
    final showDetailedProgress = widget.showDetailedProgress;
    final accent = planet.glowColor;
    final progress = planet.isStandaloneGame
        ? 1.0
        : (completedStages / math.max(1, targetStages)).clamp(0.0, 1.0);
    final earnedStars = planet.isStandaloneGame
        ? 5
        : (completedStages == 0 ? 1 : (completedStages / 3).ceil().clamp(1, 5));

    return TweenAnimationBuilder<double>(
      key: ValueKey('hub_card_${planet.id}'),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 360 + (planet.id * 90)),
      curve: Curves.easeOutBack,
      builder: (context, enter, child) {
        final clamped = enter.clamp(0.0, 1.0);
        return Opacity(
          opacity: clamped,
          child: Transform.translate(
            offset: Offset(0, 26 * (1 - enter)),
            child: Transform.scale(
              scale: 0.88 + 0.12 * enter,
              child: child,
            ),
          ),
        );
      },
      child: GestureDetector(
        onTapDown: (d) {
          _lastTapGlobal = d.globalPosition;
          setState(() => _pressed = true);
        },
        onTapUp: (d) {
          final origin = _lastTapGlobal ?? d.globalPosition;
          setState(() => _pressed = false);
          if (widget.onTapWithOrigin != null) {
            widget.onTapWithOrigin!(origin);
          } else {
            widget.onTap();
          }
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            transform: Matrix4.translationValues(
              _pressed ? 2.0 : 0.0,
              _pressed ? 2.5 : 0.0,
              0.0,
            ),
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: HubPalette.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: HubPalette.ink, width: 1.7),
              boxShadow: [
                if (!_pressed)
                  const BoxShadow(
                    color: HubPalette.ink,
                    offset: Offset(2.5, 3.5),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: PuzzleGameArtwork(
                    planet: planet,
                    locked: !unlocked,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: HubPalette.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (showDetailedProgress) ...[
                            Row(
                              children: List.generate(
                                5,
                                (i) => Icon(
                                  Icons.star_rounded,
                                  size: 12,
                                  color: i < earnedStars
                                      ? HubPalette.gold
                                      : const Color(0xFFD9E0EE),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    planet.isStandaloneGame
                                        ? 'TRENDING'
                                        : 'Lv.$completedStages/$targetStages',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: HubPalette.inkMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      minHeight: 5,
                                      backgroundColor: const Color(0xFFE9EEF8),
                                      valueColor: AlwaysStoppedAnimation(
                                        unlocked
                                            ? accent
                                            : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else
                            Text(
                              planet.shortTag,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: HubPalette.inkMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!showDetailedProgress) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: unlocked ? accent : const Color(0xFFCBD5E1),
                          border: Border.all(color: HubPalette.ink, width: 1.5),
                          boxShadow: const [
                            BoxShadow(
                              color: HubPalette.ink,
                              offset: Offset(1.2, 1.8),
                            ),
                          ],
                        ),
                        child: Icon(
                          unlocked
                              ? Icons.play_arrow_rounded
                              : Icons.lock_rounded,
                          size: 17,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating pill 4-tab bottom navigation bar with active dark capsule pill.
class PuzzleHubBottomNav extends StatelessWidget {
  const PuzzleHubBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.notificationsCount,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final int notificationsCount;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_rounded, 'Home', 0),
      (Icons.grid_view_rounded, 'Games', 0),
      (Icons.calendar_today_rounded, 'Daily', notificationsCount),
      (Icons.person_outline_rounded, 'Profile', 0),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: HubPalette.surface,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: HubPalette.ink, width: 1.8),
                boxShadow: const [
                  BoxShadow(
                    color: HubPalette.ink,
                    offset: Offset(2, 3.5),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(items.length, (i) {
                  final (icon, label, badge) = items[i];
                  final selected = i == currentIndex;
                  return Flexible(
                    flex: selected ? 2 : 1,
                    child: Semantics(
                      label: label,
                      button: true,
                      selected: selected,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 210),
                          curve: Curves.easeOutCubic,
                          height: 42,
                          padding: EdgeInsets.symmetric(
                            horizontal: selected ? 14 : 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? HubPalette.ink
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  AnimatedScale(
                                    scale: selected ? 1.08 : 1.0,
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOutBack,
                                    child: Icon(
                                      icon,
                                      size: 21,
                                      color: selected
                                          ? Colors.white
                                          : HubPalette.inkMuted,
                                    ),
                                  ),
                                  if (i == 2 && badge > 0)
                                    Positioned(
                                      right: -8,
                                      top: -5,
                                      child: Container(
                                        key: const ValueKey(
                                          'home-rewards-notification-badge',
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: HubPalette.amberDeep,
                                          borderRadius:
                                              BorderRadius.circular(99),
                                          border: Border.all(
                                            color: HubPalette.ink,
                                            width: 1.2,
                                          ),
                                        ),
                                        child: Text(
                                          '$badge',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (selected) ...[
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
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
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
