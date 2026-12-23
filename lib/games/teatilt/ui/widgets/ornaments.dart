import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/app_text.dart';

/// Maroon backdrop with a faint diamond jaali, used behind every screen.
class JaaliBackground extends StatelessWidget {
  const JaaliBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.backgroundTop, Palette.background],
        ),
      ),
      child: CustomPaint(painter: const _JaaliPainter(), child: child),
    );
  }
}

class _JaaliPainter extends CustomPainter {
  const _JaaliPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x22D9A94A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const step = 56.0;
    for (var y = -step / 2; y < size.height + step; y += step) {
      for (var x = 0.0; x < size.width + step; x += step) {
        final cx = x + ((y / step).round().isOdd ? step / 2 : 0);
        final path = Path()
          ..moveTo(cx, y - 14)
          ..lineTo(cx + 14, y)
          ..lineTo(cx, y + 14)
          ..lineTo(cx - 14, y)
          ..close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The pointed Mughal arch: straight sides, an ogee-ish top.
class ArchClipper extends CustomClipper<Path> {
  const ArchClipper({this.bottomRadius = 12});

  final double bottomRadius;

  static Path archPath(Size s, double bottomRadius) {
    final r = bottomRadius;
    final shoulder = min(s.width * 0.55, s.height * 0.5);
    return Path()
      ..moveTo(0, s.height - r)
      ..lineTo(0, shoulder)
      ..cubicTo(0, shoulder * 0.35, s.width * 0.32, shoulder * 0.12, s.width / 2, 0)
      ..cubicTo(s.width * 0.68, shoulder * 0.12, s.width, shoulder * 0.35, s.width, shoulder)
      ..lineTo(s.width, s.height - r)
      ..quadraticBezierTo(s.width, s.height, s.width - r, s.height)
      ..lineTo(r, s.height)
      ..quadraticBezierTo(0, s.height, 0, s.height - r)
      ..close();
  }

  @override
  Path getClip(Size size) => archPath(size, bottomRadius);

  @override
  bool shouldReclip(covariant ArchClipper oldClipper) => oldClipper.bottomRadius != bottomRadius;
}

/// A filled arch with a gold outline. Content sits at the bottom.
class ArchFrame extends StatelessWidget {
  const ArchFrame({
    super.key,
    required this.child,
    this.fill = Palette.maroonLight,
    this.border = Palette.gold,
    this.padding = const EdgeInsets.fromLTRB(20, 0, 20, 22),
  });

  final Widget child;
  final Color fill;
  final Color border;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ArchBorderPainter(border),
      child: ClipPath(
        clipper: const ArchClipper(),
        child: ColoredBox(
          color: fill,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _ArchBorderPainter extends CustomPainter {
  _ArchBorderPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      ArchClipper.archPath(size, 12),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _ArchBorderPainter old) => old.color != color;
}

/// Thin gold rule with a title sitting in the middle of it.
class OrnamentTitle extends StatelessWidget {
  const OrnamentTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: _Rule()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(text, style: AppText.tag(13)),
        ),
        const Expanded(child: _Rule()),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: Palette.gold)),
        Transform.rotate(
          angle: pi / 4,
          child: Container(width: 6, height: 6, color: Palette.gold),
        ),
      ],
    );
  }
}
