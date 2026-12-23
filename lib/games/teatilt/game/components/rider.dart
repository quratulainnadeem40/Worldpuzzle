import 'dart:math';
import 'dart:ui' hide Gradient;
import 'dart:ui' as ui show Gradient;

import 'package:flame/components.dart';

import '../../core/sprites.dart';
import '../../data/cities.dart';
import '../physics/tea_tray.dart';
import '../teatilt_game.dart';

/// A puff of exhaust or a skid mark, fixed to the road.
class _Mark {
  _Mark(this.along, this.across, this.life);
  final double along;
  final double across;
  double age = 0;
  final double life;
}

class _Drop {
  _Drop(this.position, this.velocity);
  Vector2 position;
  Vector2 velocity;
  double life = 0.6;
}

/// The chaiwala from above: bike, rider and the tray of cups. Each cup's
/// tea surface is drawn from the live physics, so what you see is exactly
/// what gets scored.
class Rider extends Component {
  Rider(this.game, {super.priority});

  final TeaTiltGame game;
  final _p = Paint();
  final _drops = <_Drop>[];
  final _smoke = <_Mark>[];
  final _skids = <_Mark>[];
  final _random = Random();
  double _smokeClock = 0;

  @override
  void update(double dt) {
    _updateMarks(dt);
    if (game.tray.lastSpill > 0.0004 && _drops.length < 50) {
      final origin = game.toScreen(game.bikeCentre - 0.75, game.lateral);
      for (var i = 0; i < 3; i++) {
        final a = _random.nextDouble() * 2 * pi;
        _drops.add(_Drop(
          Vector2(origin.dx, origin.dy),
          Vector2(cos(a), sin(a)) * (40 + _random.nextDouble() * 60),
        ));
      }
    }
    for (final d in _drops) {
      d.position += d.velocity * dt;
      d.velocity.scale(0.9);
      d.life -= dt;
    }
    _drops.removeWhere((d) => d.life <= 0);
  }

  void _updateMarks(double dt) {
    if (!game.running) return;
    final rear = game.bikeCentre - 1.0;

    // Exhaust: thicker when the throttle is open.
    _smokeClock -= dt;
    if (_smokeClock <= 0 && game.speed > 0.5) {
      _smokeClock = 0.12 - game.throttle * 0.07;
      _smoke.add(_Mark(rear - 0.2, game.lateral + 0.3, 0.8 + game.throttle * 0.6));
    }
    for (final m in _smoke) {
      m.age += dt;
    }
    _smoke.removeWhere((m) => m.age > m.life);

    // Rubber on the road under hard braking or a slide in a bend.
    if ((game.brake > 0.6 && game.speed > 7) || game.sliding > 0.3) {
      _skids.add(_Mark(rear, game.lateral, 6));
      if (_skids.length > 160) _skids.removeAt(0);
    }
    for (final m in _skids) {
      m.age += dt;
    }
    _skids.removeWhere((m) => m.age > m.life || m.along < game.x - 40);
  }

  void _renderMarks(Canvas canvas, double ppm) {
    _p.color = const Color(0x55141216);
    for (final m in _skids) {
      final o = game.toScreen(m.along, m.across);
      canvas.drawCircle(o, ppm * 0.09, _p);
    }
    for (final m in _smoke) {
      final t = m.age / m.life;
      final o = game.toScreen(m.along, m.across + t * 0.4);
      _p.color = Color.fromRGBO(200, 196, 190, 0.35 * (1 - t));
      canvas.drawCircle(o, ppm * (0.15 + t * 0.5), _p);
    }
  }

  @override
  void render(Canvas canvas) {
    final ppm = game.ppm;
    final centre = game.toScreen(game.bikeCentre, game.lateral);
    _renderMarks(canvas, ppm);

    // Lean: into a bend, and into each lane change. From above a leaning
    // bike looks narrower and the rider shifts to the inside.
    final lean = (game.turnAccel / 9.8 * 0.8 + game.lateralVelocity * 0.12).clamp(-0.6, 0.6);
    // Engine vibration and the suspension bounce after a bump.
    final buzz = (0.15 + game.throttle * 0.35) * (game.speed > 0.3 ? 1 : 0.6);
    final jitter = Offset((_random.nextDouble() - 0.5) * buzz, (_random.nextDouble() - 0.5) * buzz);
    final bounce = 1 + game.bump * 0.07 * sin(game.bump * 18);

    canvas.save();
    canvas.translate(centre.dx + jitter.dx, centre.dy + jitter.dy);
    canvas.rotate(game.screenAngle(game.bikeCentre) + (game.lateralVelocity * 0.06).clamp(-0.35, 0.35));
    // The player's bike is drawn a touch larger than life so the rider,
    // the bike and the chai always stand out from the traffic.
    canvas.scale(visualScale * bounce);

    // Soft shadow on the road under the bike.
    _p
      ..color = const Color(0x66000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(ppm * 0.12, ppm * 0.18), width: ppm * 1.0, height: ppm * 2.2),
            Radius.circular(ppm * 0.5)),
        _p);
    _p.maskFilter = null;

    if (game.nitroActive) _flame(canvas, ppm);
    _headlight(canvas, ppm);
    canvas.save();
    canvas.translate(lean * ppm * 0.12, 0);
    canvas.scale(1 - lean.abs() * 0.22, 1);
    Sprites.drawBike(canvas, Sprites.bikeRect(Offset.zero, ppm), game.bike, game.paint, rider: game.look);
    canvas.restore();
    _tray(canvas, ppm);
    canvas.restore();

    _p.color = const Color(0xFFB5652C);
    for (final d in _drops) {
      canvas.drawCircle(d.position.toOffset(), 2.5 + d.life * 3, _p);
    }
  }

  /// A soft pool of headlight on the road ahead of the front wheel.
  void _headlight(Canvas canvas, double ppm) {
    final night = game.level.weather == Weather.night || game.level.weather == Weather.foggy;
    final glow = Paint()
      ..shader = ui.Gradient.radial(Offset(0, -ppm * 2.0), ppm * 1.6,
          [Color.fromRGBO(255, 240, 200, night ? 0.35 : 0.05), const Color(0x00FFF0C8)]);
    canvas.drawOval(Rect.fromCenter(center: Offset(0, -ppm * 2.1), width: ppm * 2.2, height: ppm * 2.6), glow);
  }

  void _flame(Canvas canvas, double ppm) {
    final flicker = 0.8 + _random.nextDouble() * 0.4;
    final glow = Paint()
      ..shader = ui.Gradient.radial(Offset(0, ppm * 1.6), ppm * 1.4 * flicker,
          [const Color(0xDDFFE08A), const Color(0xAAFF8A3D), const Color(0x00FF5A1E)], [0, 0.45, 1]);
    canvas.drawOval(Rect.fromCenter(center: Offset(0, ppm * 1.7), width: ppm * 0.9, height: ppm * 2.4 * flicker), glow);
  }

  /// How much larger than life the player's bike is drawn.
  static const visualScale = 1.25;

  /// Saucer diameter in metres. Larger than life so the slosh is readable.
  static const _cupD = 0.3;

  void _tray(Canvas canvas, double ppm) {
    final cups = game.tray.cups;
    final cols = min(3, cups.length);
    final rows = (cups.length / 3).ceil();
    final d = _cupD * ppm;
    final tray = Rect.fromCenter(
      center: Offset(0, ppm * (0.62 + (rows - 1) * 0.14)),
      width: cols * d * 1.06 + ppm * 0.08,
      height: rows * d * 1.06 + ppm * 0.08,
    );

    // Brass tray with a raised rim.
    _p.color = const Color(0x55000000);
    canvas.drawRRect(RRect.fromRectAndRadius(tray.shift(Offset(ppm * 0.06, ppm * 0.08)), const Radius.circular(5)), _p);
    _p.shader = ui.Gradient.linear(
      tray.topLeft,
      tray.bottomRight,
      [const Color(0xFFF0D184), const Color(0xFFB88A3A), const Color(0xFFDDB466)],
      [0, 0.6, 1],
    );
    canvas.drawRRect(RRect.fromRectAndRadius(tray, const Radius.circular(5)), _p);
    _p.shader = null;
    _p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF8C6A28);
    canvas.drawRRect(RRect.fromRectAndRadius(tray.deflate(2), const Radius.circular(4)), _p);
    _p.style = PaintingStyle.fill;

    for (var i = 0; i < cups.length; i++) {
      final row = i ~/ 3;
      final inRow = min(3, cups.length - row * 3);
      final col = i % 3;
      final at = Offset(
        (col - (inRow - 1) / 2) * d * 1.06,
        tray.top + ppm * 0.04 + d * 1.06 * (row + 0.5),
      );
      _cup(canvas, at, d / 2, cups[i], i);
    }
  }

  /// A cup on its saucer, from above. The tea surface shines where the
  /// liquid is piling up, so the player can read the slosh at a glance.
  void _cup(Canvas canvas, Offset at, double r, Cup cup, int index) {
    // The sprite is 0.34 m across for a 0.32 m saucer.
    final half = r * 0.34 / 0.32;
    Sprites.draw(canvas, Sprites.cup, Rect.fromCenter(center: at, width: half * 2, height: half * 2));

    final teaR = half * 0.52 * (0.55 + 0.45 * cup.fill);
    final lean = Offset(cup.side, -cup.forward) * (teaR * 1.4);
    final shine = at + Offset(lean.dx.clamp(-teaR * 0.55, teaR * 0.55), lean.dy.clamp(-teaR * 0.55, teaR * 0.55));
    _p.shader = ui.Gradient.radial(
        shine, teaR * 1.5, [const Color(0xFFE6B07A), const Color(0xFFB8763C), const Color(0xFF6E3A16)], [0, 0.45, 1]);
    canvas.drawCircle(at, teaR, _p);
    _p.shader = null;
    _p.color = const Color(0x88FFF4DC);
    canvas.drawCircle(shine.translate(-teaR * 0.2, -teaR * 0.2), teaR * 0.2, _p);

    // Steam: thin wisps drifting off hot chai.
    if (cup.fill > 0.3) {
      final t = game.elapsed * 1.6 + index * 1.3;
      final steam = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.12
        ..strokeCap = StrokeCap.round;
      for (var k = 0; k < 2; k++) {
        final phase = (t + k * 0.5) % 1.0;
        final base = at.translate((k - 0.5) * r * 0.5, -r * (0.2 + phase * 1.6));
        final path = Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(base.dx + r * 0.35 * sin(t * 3 + k), base.dy - r * 0.4, base.dx, base.dy - r * 0.8);
        steam.color = Color.fromRGBO(255, 255, 255, 0.3 * (1 - phase) * cup.fill);
        canvas.drawPath(path, steam);
      }
    }
  }
}
