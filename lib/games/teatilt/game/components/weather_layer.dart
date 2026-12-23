import 'dart:math';
import 'dart:ui' hide Gradient;
import 'dart:ui' as ui show Gradient;

import 'package:flame/components.dart';

import '../../data/cities.dart';
import '../teatilt_game.dart';

/// Rain, fog, wind, darkness and speed streaks on top of the street.
class WeatherLayer extends Component {
  WeatherLayer(this.game, {super.priority});

  final TeaTiltGame game;
  final _p = Paint();
  final _random = Random(7);
  late final List<Vector2> _particles = List.generate(
    game.level.weather == Weather.rainy ? 160 : 40,
    (_) => Vector2(_random.nextDouble(), _random.nextDouble()),
  );
  late final List<Vector2> _streaks = List.generate(
    18,
    (_) => Vector2(_random.nextDouble(), _random.nextDouble()),
  );

  Weather get _weather => game.level.weather;

  @override
  void update(double dt) {
    final flow = game.speed * game.ppm / game.size.y;
    for (final s in _streaks) {
      s.y += dt * flow * 1.6;
      if (s.y > 1) {
        s.y -= 1;
        s.x = _random.nextDouble();
      }
    }
    switch (_weather) {
      case Weather.rainy:
        for (final p in _particles) {
          p.y += dt * (1.4 + flow);
          p.x += dt * 0.1;
          _wrap(p);
        }
      case Weather.windy:
        final gust = sin(game.elapsed * 0.7) * sin(game.elapsed * 1.9 + 1);
        for (final p in _particles) {
          p.x += dt * gust * 0.6;
          p.y += dt * (0.1 + flow);
          _wrap(p);
        }
      default:
        break;
    }
  }

  void _wrap(Vector2 p) {
    if (p.y > 1) p.y -= 1;
    if (p.y < 0) p.y += 1;
    if (p.x > 1) p.x -= 1;
    if (p.x < 0) p.x += 1;
  }

  @override
  void render(Canvas canvas) {
    final size = game.size;
    final full = Offset.zero & size.toSize();

    switch (_weather) {
      case Weather.rainy:
        _p
          ..color = const Color(0x88DCE6F0)
          ..strokeWidth = 1.5;
        for (final p in _particles) {
          final o = Offset(p.x * size.x, p.y * size.y);
          canvas.drawLine(o, o.translate(2, 12), _p);
        }
        canvas.drawRect(full, Paint()..color = const Color(0x1A3C5A78));
      case Weather.windy:
        _p.color = const Color(0xAA8C6A2E);
        for (final p in _particles) {
          canvas.save();
          canvas.translate(p.x * size.x, p.y * size.y);
          canvas.rotate(game.elapsed * 4 + p.y * 6);
          canvas.drawOval(const Rect.fromLTWH(-5, -2, 10, 4), _p);
          canvas.restore();
        }
      case Weather.foggy:
        _p.shader = ui.Gradient.linear(
          Offset(0, game.riderY - game.ppm * 3),
          Offset.zero,
          [const Color(0x00E6E8E3), const Color(0xF2E6E8E3)],
        );
        canvas.drawRect(full, _p);
        _p.shader = null;
      case Weather.night:
        _night(canvas, full);
      case Weather.sunny:
        break;
    }

    if (game.speed > 14 || game.nitroActive) {
      final strength = ((game.speed - 14) / 12).clamp(0.0, 1.0) + (game.nitroActive ? 0.5 : 0);
      _p
        ..color = Color.fromRGBO(255, 255, 255, 0.25 * strength.clamp(0, 1))
        ..strokeWidth = 2;
      for (final s in _streaks) {
        // Streaks hug the edges of the screen so the road stays readable.
        final x = s.x < 0.5 ? s.x * size.x * 0.3 : size.x - (s.x - 0.5) * size.x * 0.3;
        final y = s.y * size.y;
        canvas.drawLine(Offset(x, y), Offset(x, y + 30 + 40 * strength), _p);
      }
    }
  }

  void _night(Canvas canvas, Rect full) {
    final lamp = game.toScreen(game.x, game.lateral);
    canvas.saveLayer(full, Paint());
    canvas.drawRect(full, Paint()..color = const Color(0xA0060818));
    final reach = game.ppm * 18;
    // The beam points where the bike points, so it sweeps round bends.
    final turn = game.screenAngle(game.x);
    Offset at(double dx, double dy) => lamp + Offset(dx * cos(turn) - dy * sin(turn), dx * sin(turn) + dy * cos(turn));
    final far = at(0, -reach);
    final l0 = at(-6, 0), l1 = at(-game.ppm * 3.5, -reach), r1 = at(game.ppm * 3.5, -reach), r0 = at(6, 0);
    final beam = Path()
      ..moveTo(l0.dx, l0.dy)
      ..lineTo(l1.dx, l1.dy)
      ..lineTo(r1.dx, r1.dy)
      ..lineTo(r0.dx, r0.dy)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = ui.Gradient.linear(
          lamp,
          far,
          [const Color(0xDD000000), const Color(0x00000000)],
        ),
    );
    // Street lamps along the pavement every 30 m.
    final lampPaint = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = const Color(0x88000000);
    final first = (game.x / 30).floor() - 2;
    for (var i = first; i < first + 6; i++) {
      for (final side in const [-1, 1]) {
        final at = game.toScreen(i * 30.0, side * 6.2);
        canvas.drawCircle(at, game.ppm * 2.6, lampPaint);
      }
    }
    canvas.restore();
    canvas.drawPath(beam, Paint()..color = const Color(0x14FFE7A3));
  }
}
