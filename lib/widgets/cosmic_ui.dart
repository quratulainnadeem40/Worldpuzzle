import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/core/theme.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

/// Deep-space cosmic backdrop with twinkling starfield and soft ambient nebula.
class CosmicBackground extends StatelessWidget {
  final Widget child;
  final Color accentColor;
  final Color secondaryAccent;
  final int starSeed;
  final int starCount;

  const CosmicBackground({
    super.key,
    required this.child,
    this.accentColor = const Color(0xFF1D4ED8),
    this.secondaryAccent = const Color(0xFF6D28D9),
    this.starSeed = 108,
    this.starCount = 85,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF04091E),
            Color(0xFF0A1438),
            Color(0xFF090F2B),
            Color(0xFF030616),
          ],
          stops: [0.0, 0.36, 0.72, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _CosmicBackdropPainter(
                accentColor: accentColor,
                secondaryAccent: secondaryAccent,
                seed: starSeed,
                starCount: starCount,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _CosmicBackdropPainter extends CustomPainter {
  final Color accentColor;
  final Color secondaryAccent;
  final int seed;
  final int starCount;

  const _CosmicBackdropPainter({
    required this.accentColor,
    required this.secondaryAccent,
    required this.seed,
    required this.starCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Upper nebula glow
    final topGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.06),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.25, size.height * 0.14),
          radius: size.width * 0.78,
        ),
      );
    canvas.drawRect(Offset.zero & size, topGlow);

    // Lower secondary nebula glow
    final bottomGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          secondaryAccent.withValues(alpha: 0.22),
          secondaryAccent.withValues(alpha: 0.05),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.78, size.height * 0.78),
          radius: size.width * 0.75,
        ),
      );
    canvas.drawRect(Offset.zero & size, bottomGlow);

    final rng = math.Random(seed);
    final starPaint = Paint();
    for (var i = 0; i < starCount; i++) {
      final pt = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );
      final radius = 0.55 + rng.nextDouble() * 1.35;
      starPaint.color = Colors.white.withValues(
        alpha: 0.18 + rng.nextDouble() * 0.65,
      );
      canvas.drawCircle(pt, radius, starPaint);
    }

    // Crisp 4-point sparkle stars
    for (var i = 0; i < 10; i++) {
      final pt = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );
      final len = 3.5 + rng.nextDouble() * 3.0;
      starPaint
        ..color = AppColors.crystalCyan.withValues(alpha: 0.55)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(pt.dx - len, pt.dy),
        Offset(pt.dx + len, pt.dy),
        starPaint,
      );
      canvas.drawLine(
        Offset(pt.dx, pt.dy - len),
        Offset(pt.dx, pt.dy + len),
        starPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CosmicBackdropPainter oldDelegate) {
    return oldDelegate.accentColor != accentColor ||
        oldDelegate.secondaryAccent != secondaryAccent ||
        oldDelegate.seed != seed ||
        oldDelegate.starCount != starCount;
  }
}

/// Elevated cosmic panel with subtle specular rim, crisp border, and ambient glow.
class CosmicGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color borderColor;
  final Color glowColor;
  final List<Color>? gradientColors;
  final double borderWidth;

  const CosmicGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 22,
    this.borderColor = const Color(0xFF38BDF8),
    this.glowColor = const Color(0xFF00CFFF),
    this.gradientColors,
    this.borderWidth = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    final colors = gradientColors ??
        const [
          Color(0xEB102254),
          Color(0xEC081232),
        ];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor.withValues(alpha: 0.65),
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor.withValues(alpha: 0.18),
            blurRadius: 16,
            spreadRadius: -3,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle top inner rim highlight
          Positioned(
            top: 0,
            left: borderRadius * 0.6,
            right: borderRadius * 0.6,
            child: IgnorePointer(
              child: Container(
                height: 1.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.white.withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: padding,
            child: child,
          ),
        ],
      ),
    );
  }
}

/// Interactive currency pill for Coins or Gems with optional quick-shop "+" chip.
class CosmicCurrencyPill extends StatelessWidget {
  final IconData icon;
  final int value;
  final Color accentColor;
  final VoidCallback? onTap;
  final bool showAddBadge;
  final bool compact;

  const CosmicCurrencyPill({
    super.key,
    required this.icon,
    required this.value,
    required this.accentColor,
    this.onTap,
    this.showAddBadge = false,
    this.compact = false,
  });

  String _format(int amount) {
    if (amount >= 100000) {
      return '${(amount / 1000).toStringAsFixed(0)}k';
    }
    return amount.toString();
  }

  @override
  Widget build(BuildContext context) {
    final content = Container(
      height: compact ? 36 : 42,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF132963),
            Color(0xFF091538),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.62),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.18),
            blurRadius: 10,
            spreadRadius: -2,
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: accentColor,
              size: compact ? 16 : 20,
              shadows: [
                Shadow(color: accentColor.withValues(alpha: 0.7), blurRadius: 8),
              ],
            ),
            const SizedBox(width: 5),
            Text(
              _format(value),
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 12.5 : 14.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (showAddBadge) ...[
              const SizedBox(width: 5),
              Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF4ADE80),
                      Color(0xFF15803D),
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return content;

    return GestureDetector(
      onTap: onTap,
      child: content,
    );
  }
}

/// Unified top navigation bar with glossy back action, title, and trailing slot.
class CosmicTopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final String backLabel;
  final Widget? trailing;
  final Color accentColor;
  final bool compact;

  const CosmicTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.backLabel = 'Back',
    this.trailing,
    this.accentColor = AppColors.crystalCyan,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return CosmicGlassCard(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 8 : 10,
      ),
      borderRadius: 20,
      borderColor: accentColor,
      glowColor: accentColor,
      child: Row(
        children: [
          if (onBack != null) ...[
            ArcadeButton(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 11,
                vertical: compact ? 7 : 9,
              ),
              borderRadius: 14,
              borderColor: const Color(0xFF7DD3FC),
              onTap: onBack!,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_back_rounded, size: compact ? 16 : 18),
                  if (backLabel.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    Text(
                      backLabel,
                      style: TextStyle(
                        fontSize: compact ? 10.5 : 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: compact ? 8 : 12),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: onBack == null
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign:
                      onBack == null ? TextAlign.left : TextAlign.center,
                  style: TextStyle(
                    fontSize: compact ? 16 : 19,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign:
                        onBack == null ? TextAlign.left : TextAlign.center,
                    style: TextStyle(
                      fontSize: compact ? 9.5 : 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.royalGold,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: compact ? 8 : 12),
            trailing!,
          ] else if (onBack != null)
            SizedBox(width: compact ? 42 : 56),
        ],
      ),
    );
  }
}
