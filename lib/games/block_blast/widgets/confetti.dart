import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme.dart';

class _Bit {
  double x, y, vx, vy, rot;
  final double vr, w, h, sway;
  final Color color;
  _Bit(this.x, this.y, this.vx, this.vy, this.rot, this.vr, this.w, this.h, this.sway, this.color);
}

/// Candy confetti that rains down once (new best score).
class ConfettiLayer extends StatefulWidget {
  const ConfettiLayer({super.key});

  @override
  State<ConfettiLayer> createState() => _ConfettiLayerState();
}

class _ConfettiLayerState extends State<ConfettiLayer> with SingleTickerProviderStateMixin {
  final List<_Bit> bits = [];
  late final Ticker ticker;
  Duration last = Duration.zero;
  Size area = Size.zero;
  double age = 0;

  @override
  void initState() {
    super.initState();
    ticker = createTicker(_tick)..start();
  }

  void _spawn(Size s) {
    final r = Random();
    for (var i = 0; i < 140; i++) {
      bits.add(_Bit(
        r.nextDouble() * s.width,
        -20 - r.nextDouble() * s.height * 0.6,
        (r.nextDouble() - 0.5) * 60,
        120 + r.nextDouble() * 160,
        r.nextDouble() * pi,
        (r.nextDouble() - 0.5) * 8,
        7 + r.nextDouble() * 6,
        10 + r.nextDouble() * 8,
        r.nextDouble() * pi * 2,
        P.block[1 + r.nextInt(7)],
      ));
    }
  }

  void _tick(Duration t) {
    final dt = last == Duration.zero ? 0.016 : (t - last).inMicroseconds / 1e6;
    last = t;
    age += dt;
    if (bits.isEmpty && area != Size.zero && age < 0.5) _spawn(area);
    for (final b in bits) {
      b.x += (b.vx + sin(age * 3 + b.sway) * 40) * dt;
      b.y += b.vy * dt;
      b.rot += b.vr * dt;
    }
    bits.removeWhere((b) => b.y > area.height + 40);
    if (age > 1 && bits.isEmpty) ticker.stop();
    setState(() {});
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, cons) {
      area = Size(cons.maxWidth, cons.maxHeight);
      return CustomPaint(size: area, painter: _ConfettiPainter(bits));
    });
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_Bit> bits;
  _ConfettiPainter(this.bits);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    for (final b in bits) {
      canvas.save();
      canvas.translate(b.x, b.y);
      canvas.rotate(b.rot);
      // fake 3D flip: width follows a cosine as the piece tumbles
      final w = b.w * cos(b.rot * 1.7).abs().clamp(0.2, 1.0);
      p.color = b.color;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: b.h), const Radius.circular(2)), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => true;
}
