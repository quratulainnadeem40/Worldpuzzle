import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/sprites.dart';
import '../../data/bikes.dart';
import '../../data/wardrobe.dart';

/// The Home screen's hero: the player's own bike and rider seen from above,
/// weaving up the road past traffic and through a trail of coins. It is the
/// game in one picture and changes as the player buys bikes and clothes.
class RideHero extends StatefulWidget {
  const RideHero({super.key, required this.bike, required this.paint, required this.look, this.height = 210});

  final Bike bike;
  final Color paint;
  final RiderLook look;
  final double height;

  @override
  State<RideHero> createState() => _RideHeroState();
}

class _RideHeroState extends State<RideHero> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 8))
    ..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _clock,
            builder: (context, _) => CustomPaint(
              painter: _HeroPainter(t: _clock.value, bike: widget.bike, bodyColour: widget.paint, look: widget.look),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroPainter extends CustomPainter {
  _HeroPainter({required this.t, required this.bike, required this.bodyColour, required this.look});

  /// 0..1 over an eight-second loop.
  final double t;
  final Bike bike;
  final Color bodyColour;
  final RiderLook look;

  static const _cars = ['car_red', 'rickshaw', 'car_white', 'bus', 'car_taxi', 'qingqi'];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // The road runs left to right so it fills a wide card.
    final ppm = h / 11;
    final laneW = 3.2 * ppm;
    final roadTop = (h - laneW * 3) / 2;
    final travel = t * 8 * 14 * ppm; // 14 m/s

    // Walls and verge.
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF5B4636));
    final brick = Paint()..color = const Color(0xFF7A3B2E);
    for (final y in [0.0, roadTop + laneW * 3 + ppm * 0.35]) {
      final band = Rect.fromLTWH(0, y, w, roadTop - ppm * 0.35);
      canvas.drawRect(band, brick);
      final joint = Paint()..color = const Color(0x33000000);
      for (var x = -(travel % 40); x < w; x += 40) {
        canvas.drawRect(Rect.fromLTWH(x, band.top, 2, band.height), joint);
      }
    }

    // Asphalt with a soft centre sheen.
    final road = Rect.fromLTWH(0, roadTop, w, laneW * 3);
    canvas.drawRect(
      road,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF34323A), Color(0xFF45424B), Color(0xFF34323A)],
        ).createShader(road),
    );
    final edge = Paint()..color = const Color(0xFFE9E1D2);
    canvas.drawRect(Rect.fromLTWH(0, roadTop, w, 3), edge);
    canvas.drawRect(Rect.fromLTWH(0, road.bottom - 3, w, 3), edge);
    final dash = Paint()..color = const Color(0xCCF2E9D8);
    final period = 6 * ppm;
    for (var lane = 1; lane < 3; lane++) {
      final y = roadTop + laneW * lane - 1.5;
      for (var x = -(travel % period); x < w; x += period) {
        canvas.drawRect(Rect.fromLTWH(x, y, period * 0.5, 3), dash);
      }
    }

    double laneY(double lane) => roadTop + laneW * (lane + 0.5);

    // Slower traffic drifting backwards relative to the rider.
    for (var i = 0; i < 3; i++) {
      final name = _cars[i * 2 % _cars.length];
      final sprite = Sprites.vehicle(name);
      if (sprite == null) continue;
      final (sheet, _) = sprite;
      final span = w + sheet.lengthM * ppm * 2;
      final x = w + sheet.lengthM * ppm - ((travel * 0.45 + i * span / 3) % span);
      _sideways(canvas, Offset(x, laneY(i == 1 ? 0 : 2)), sheet, ppm);
    }

    // The rider sways between lanes; [laneAt] says where it is at a time.
    final speedPx = 14 * ppm;
    final seconds = t * 8;
    double laneAt(double s) => 1 + sin(2 * pi * s / 4) * 0.35;
    final riderX = w * 0.34;

    // Coins sit on the rider's path and vanish with a flash as it rides
    // through them, the same as in a real ride. Seven coins, then a gap.
    final coin = Sprites.coin;
    final gap = 112 * ppm / 40;
    final first = (travel / gap).floor();
    for (var k = -5; k * gap < w; k++) {
      final slot = first + k;
      if (slot % 10 >= 7) continue;
      final x = riderX + k * gap - (travel % gap) + gap * 3;
      final y = laneY(laneAt(seconds + (x - riderX) / speedPx));
      final behind = riderX + ppm * 0.6 - x;
      if (behind > 0) {
        // Just collected: a quick golden flash.
        if (behind < ppm * 2.2) {
          final f = behind / (ppm * 2.2);
          canvas.drawCircle(
            Offset(x + behind * 0.9, y),
            ppm * (0.4 + f * 0.6),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3 * (1 - f)
              ..color = Color.fromRGBO(255, 216, 107, 1 - f),
          );
        }
        continue;
      }
      final spin = cos(t * pi * 2 * 5 + slot * 0.5).abs();
      final d = ppm * 0.8;
      Sprites.draw(canvas, coin, Rect.fromCenter(center: Offset(x, y), width: d * (0.25 + 0.75 * spin), height: d));
    }

    // The player, drawn larger than life so the rider and chai stand out.
    const scale = 1.6;
    final centre = Offset(riderX, laneY(laneAt(seconds)));
    canvas.drawOval(
      Rect.fromCenter(
          center: centre.translate(-ppm * 0.1, ppm * 0.4), width: ppm * 2.4 * scale, height: ppm * 1.0 * scale),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(pi / 2 + cos(2 * pi * seconds / 4) * 0.08);
    canvas.scale(scale);
    _tray(canvas, ppm);
    Sprites.drawBike(canvas, Sprites.bikeRect(Offset.zero, ppm), bike, bodyColour, rider: look);
    canvas.restore();

    // Warm vignette so the card reads as a lit scene.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, 0),
          radius: 1.2,
          colors: [Color(0x00000000), Color(0x88200A10)],
        ).createShader(Offset.zero & size),
    );
  }

  void _sideways(Canvas canvas, Offset centre, SpriteSheet sheet, double ppm) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(pi / 2);
    Sprites.draw(canvas, sheet.image,
        Rect.fromCenter(center: Offset.zero, width: sheet.widthM * ppm, height: sheet.lengthM * ppm));
    canvas.restore();
  }

  /// Brass tray of three cups behind the rider, in bike space (front is up).
  void _tray(Canvas canvas, double ppm) {
    final tray = Rect.fromCenter(center: Offset(0, ppm * 0.62), width: ppm * 0.95, height: ppm * 0.42);
    canvas.drawRRect(
      RRect.fromRectAndRadius(tray, Radius.circular(ppm * 0.08)),
      Paint()..shader = const LinearGradient(colors: [Color(0xFFE9C878), Color(0xFFB88A3A)]).createShader(tray),
    );
    final d = ppm * 0.27;
    for (var i = 0; i < 3; i++) {
      final c = Offset(tray.left + tray.width * (0.2 + i * 0.3), tray.center.dy);
      Sprites.draw(canvas, Sprites.cup, Rect.fromCenter(center: c, width: d, height: d));
      canvas.drawCircle(c, d * 0.24, Paint()..color = const Color(0xFFB5652C));
    }
  }

  @override
  bool shouldRepaint(covariant _HeroPainter old) =>
      old.t != t || old.bike.id != bike.id || old.bodyColour != bodyColour || old.look != look;
}
