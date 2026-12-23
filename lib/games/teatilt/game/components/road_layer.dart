import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../level_layout.dart';
import '../road_theme.dart';
import '../../core/sprites.dart';
import '../teatilt_game.dart';
import '../track.dart';

/// Tarmac, lane markings and everything fixed to the road: bends, chowks,
/// breakers, potholes, mud, zebra crossings, signals and the finish line.
///
/// The road itself is drawn as strips that follow the track, so it bends
/// and doubles back. Things on the road are drawn in a local frame: the
/// canvas is moved to a point on the road and turned to match it, and
/// inside that frame x is metres across and y is metres back along it.
class RoadLayer extends Component {
  RoadLayer(this.game, {super.priority}) : theme = RoadTheme.of(game.level);

  final TeaTiltGame game;
  final RoadTheme theme;
  final _p = Paint();

  Color get _tarmac => theme.tarmac;
  Color get _verge => theme.verge;
  Color get _wallFace => theme.wallFace;
  Color get _wallTop => theme.wallTop;
  Color get _white => theme.lines;
  Color get _hazardRed => theme.accent;
  static const _yellow = Color(0xFFE9C23B);

  Track get _track => game.track;

  /// Road distance at the origin of the current local frame.
  double _anchor = 0;

  double _sx(double lateral) => lateral * game.ppm;
  double _y(double along) => -(along - _anchor) * game.ppm;

  /// Draws [paint] with the canvas moved and turned to the road at [along].
  void _frame(Canvas canvas, double along, void Function() paint) {
    final o = game.toScreen(along, 0);
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(game.screenAngle(along));
    _anchor = along;
    paint();
    canvas.restore();
  }

  bool _onScreen(double along, [double margin = 6]) {
    final o = game.toScreen(along, 0);
    final m = margin * game.ppm;
    return o.dy > -m && o.dy < game.size.y + m && o.dx > -m && o.dx < game.size.x + m;
  }

  /// Road distances worth drawing this frame. The far end reaches past the
  /// top of the screen so a U-turn's return leg is drawn as it swings in.
  (double, double) get _span {
    final behind = (game.size.y - game.riderY) / game.ppm + 8;
    return (game.x - behind, game.x + game.aheadVisible + 45);
  }

  @override
  void render(Canvas canvas) {
    final w = game.size.x;
    final h = game.size.y;

    _p.color = _verge;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _p);
    if (theme.hasWater) _water(canvas);
    _scenery(canvas);

    final (from, to) = _span;
    const half = Road.halfWidth;
    const wall = Road.wall;

    // Walls first, as one wide strip, then the tarmac on top of them.
    _p.color = _wallFace;
    canvas.drawPath(_strip(from, to, -half - wall, half + wall), _p);
    _p.color = _wallTop;
    canvas.drawPath(_strip(from, to, -half - wall * 0.75, -half - wall * 0.25), _p);
    canvas.drawPath(_strip(from, to, half + wall * 0.25, half + wall * 0.75), _p);
    _p.color = _tarmac;
    canvas.drawPath(_strip(from, to, -half, half), _p);

    // Coloured blocks on the walls, fixed to the road so they stream past.
    _p.color = _hazardRed;
    for (var s = (from / 4).floor() * 4.0; s < to; s += 4) {
      canvas.drawPath(_strip(s, s + 1, -half - wall * 0.75, -half - wall * 0.25, step: 1), _p);
      canvas.drawPath(_strip(s, s + 1, half + wall * 0.25, half + wall * 0.75, step: 1), _p);
    }

    // Repair patches on the tarmac.
    for (var i = (from / 9).floor(); i * 9.0 < to; i++) {
      final r = Random(i * 7349);
      final lateral = (r.nextDouble() * 2 - 1) * (half - 0.6);
      final colour = r.nextBool() ? const Color(0x14FFFFFF) : const Color(0x22000000);
      final pw = 0.6 + r.nextDouble() * 1.2;
      final ph = 0.4 + r.nextDouble() * 0.8;
      if (!_onScreen(i * 9.0, 4)) continue;
      _frame(canvas, i * 9.0, () {
        _p.color = colour;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(_sx(lateral), 0), width: game.ppm * pw, height: game.ppm * ph),
            Radius.circular(game.ppm * 0.2),
          ),
          _p,
        );
      });
    }

    // Dashed white lines between the lanes.
    _p.color = _white;
    for (var lane = 0; lane < Road.lanes - 1; lane++) {
      final divider = Road.laneCentre(lane) + Road.laneWidth / 2;
      for (var s = (from / 6).floor() * 6.0; s < to; s += 6) {
        canvas.drawPath(_strip(s, s + 3, divider - 0.07, divider + 0.07, step: 1), _p);
      }
    }

    _turnMarkings(canvas);

    for (final f in game.layout.features) {
      final visible = f.kind == FeatureKind.works ? f.end > from && f.x < to : _onScreen(f.x, 20);
      if (visible) _frame(canvas, f.x, () => _feature(canvas, f));
    }
    for (final c in game.layout.crossings) {
      if (_onScreen(c.x, 8)) _frame(canvas, c.x, () => _crossing(canvas, c));
    }
    for (final s in game.layout.signals) {
      if (_onScreen(s.x, 30)) _frame(canvas, s.x, () => _chowk(canvas, s));
    }
    if (_onScreen(game.finishX, 12)) _frame(canvas, game.finishX, () => _finishLine(canvas));
  }

  /// A band of road from [from] to [to] metres along, between [inner] and
  /// [outer] metres across, as one closed path that follows the bends.
  Path _strip(double from, double to, double inner, double outer, {double step = 1.5}) {
    final path = Path();
    final count = max(1, ((to - from) / step).ceil());
    for (var i = 0; i <= count; i++) {
      final s = from + (to - from) * i / count;
      final o = game.toScreen(s, inner);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    for (var i = count; i >= 0; i--) {
      final s = from + (to - from) * i / count;
      final o = game.toScreen(s, outer);
      path.lineTo(o.dx, o.dy);
    }
    return path..close();
  }

  /// The sea or a canal along the right-hand side of the road.
  void _water(Canvas canvas) {
    final (from, to) = _span;
    final sea = theme.water == Water.sea;
    const bank = Road.halfWidth + Road.wall;
    final start = bank + (sea ? 0.4 : 2.2);
    final width = sea ? 60.0 : 7.0;
    if (!sea) {
      // A paved towpath and a grassy bank on the far side of the canal.
      _p.color = const Color(0xFFB9AE9A);
      canvas.drawPath(_strip(from, to, bank + 1.4, start, step: 3), _p);
      _p.color = const Color(0xFF4F7A3A);
      canvas.drawPath(_strip(from, to, start + width, start + width + 40, step: 3), _p);
    }
    _p.color = sea ? const Color(0xFF2F7FA8) : const Color(0xFF3E7F7A);
    canvas.drawPath(_strip(from, to, start, start + width, step: 3), _p);
    _p.color = const Color(0x55FFFFFF);
    final drift = (game.elapsed * (sea ? 0.6 : 1.2)) % 3;
    for (var s = (from / 3).floor() * 3.0 + drift; s < to; s += 3) {
      final lane = sea ? 0.2 : 1.5 + (s % 9) / 3;
      canvas.drawPath(_strip(s, s + 1, start + lane, start + lane + 0.25, step: 1), _p);
    }
  }

  /// Chevron boards on the outside of every proper turn, and SLOW / U-TURN
  /// painted on the road before the sharp ones.
  void _turnMarkings(Canvas canvas) {
    final (from, to) = _span;
    final ppm = game.ppm;
    for (final t in _track.pieces) {
      if (!t.isTurn || t.end < from - 30 || t.start > to + 30) continue;
      final sharp = t.curvature.abs() > 1 / 45;
      final side = t.curvature > 0 ? -1.0 : 1.0; // outside of the bend
      if (sharp) {
        for (var s = t.start - 4; s < t.end; s += 6) {
          if (!_onScreen(s, 4)) continue;
          _frame(canvas, s, () {
            final at = Offset(_sx(side * (Road.halfWidth + Road.wall + 0.6)), 0);
            final board = Rect.fromCenter(center: at, width: ppm * 0.35, height: ppm * 1.1);
            _p.color = const Color(0x55000000);
            canvas.drawRect(board.shift(const Offset(3, 3)), _p);
            _p.color = _yellow;
            canvas.drawRect(board, _p);
            _p.color = const Color(0xFF1C1A20);
            final dir = -side; // chevrons point into the turn
            for (final dy in [-0.3, 0.15]) {
              final c = at.translate(0, ppm * dy);
              canvas.drawPath(
                Path()
                  ..moveTo(c.dx - dir * ppm * 0.12, c.dy - ppm * 0.18)
                  ..lineTo(c.dx + dir * ppm * 0.14, c.dy)
                  ..lineTo(c.dx - dir * ppm * 0.12, c.dy + ppm * 0.18)
                  ..lineTo(c.dx - dir * ppm * 0.02, c.dy)
                  ..close(),
                _p,
              );
            }
          });
        }
        final markAt = t.start - 22;
        if (_onScreen(markAt, 6)) {
          _frame(canvas, markAt, () => _roadText(canvas, t.isUTurn ? 'U-TURN' : 'SLOW'));
        }
      }
    }
  }

  final _texts = <String, TextPainter>{};

  /// Big white letters painted across the lanes.
  void _roadText(Canvas canvas, String text) {
    final painter = _texts[text] ??= TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontFamily: 'LilitaOne', fontSize: 40, color: Color(0xDDF2E9D8), letterSpacing: 4),
      ),
    )
      ..textDirection = TextDirection.ltr
      ..layout();
    final scale = (Road.halfWidth * 1.5 * game.ppm) / painter.width;
    canvas.save();
    // Painted long so it reads at speed.
    canvas.scale(scale, scale * 1.6);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  /// A chowk: a cross road cutting through both walls, with a stop line,
  /// the signal gantry, and cross traffic that flows while our light is red.
  void _chowk(Canvas canvas, TrafficSignal s) {
    final ppm = game.ppm;
    const half = TeaTiltGame.chowkHalf;
    const reach = Road.halfWidth + 40;

    _p.color = _tarmac;
    canvas.drawRect(Rect.fromLTRB(_sx(-reach), _y(s.x + half), _sx(reach), _y(s.x - half)), _p);
    // Kerbs of the cross road outside our walls.
    _p.color = _wallFace;
    for (final edge in [s.x + half, s.x - half]) {
      for (final sign in [-1.0, 1.0]) {
        final a = sign * (Road.halfWidth + Road.wall);
        canvas.drawRect(
            Rect.fromLTRB(min(_sx(a), _sx(sign * reach)), _y(edge) - ppm * 0.15, max(_sx(a), _sx(sign * reach)),
                _y(edge) + ppm * 0.15),
            _p);
      }
    }
    // Centre line of the cross road, outside the junction box.
    _p.color = _yellow;
    for (final sign in [-1.0, 1.0]) {
      for (var a = Road.halfWidth + 1.0; a < reach; a += 3) {
        canvas.drawRect(Rect.fromLTRB(_sx(sign * a), _y(s.x) - 2, _sx(sign * (a + 1.6)), _y(s.x) + 2), _p);
      }
    }
    // Box junction hatching.
    _p
      ..color = const Color(0x55E9C23B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(Rect.fromLTRB(_sx(-Road.halfWidth), _y(s.x + half), _sx(Road.halfWidth), _y(s.x - half)), _p);
    _p.style = PaintingStyle.fill;

    // Cross traffic.
    for (final car in game.crossCars(s)) {
      final sprite = Sprites.vehicle(car.sprite);
      if (sprite == null) continue;
      final (sheet, body) = sprite;
      final k = VehicleKind.car.length / body;
      canvas.save();
      canvas.translate(_sx(car.lateral), _y(s.x + car.along));
      canvas.rotate(car.direction > 0 ? pi / 2 : -pi / 2);
      Sprites.draw(canvas, sheet.image,
          Rect.fromCenter(center: Offset.zero, width: sheet.widthM * k * ppm, height: sheet.lengthM * k * ppm));
      canvas.restore();
    }

    _anchor = s.x;
    _signal(canvas, s);
  }

  void _feature(Canvas canvas, RoadFeature f) {
    final ppm = game.ppm;
    final y = _y(f.x);
    switch (f.kind) {
      case FeatureKind.breaker:
        final band = Rect.fromLTRB(_sx(-Road.halfWidth), y - ppm * 0.5, _sx(Road.halfWidth), y + ppm * 0.5);
        _p.color = _yellow;
        canvas.drawRect(band, _p);
        _p.color = const Color(0xFF2A2A2A);
        for (var x = band.left; x < band.right; x += ppm * 1.2) {
          canvas.drawRect(Rect.fromLTRB(x, band.top, min(band.right, x + ppm * 0.6), band.bottom), _p);
        }
      case FeatureKind.pothole:
        final centre = Offset(_sx(Road.laneCentre(f.lane!)), y);
        _p.color = const Color(0xFF2B2830);
        canvas.drawOval(Rect.fromCenter(center: centre, width: ppm * 1.4, height: ppm * 1.0), _p);
        _p.color = const Color(0xFF6E6876);
        canvas.drawOval(
            Rect.fromCenter(center: centre.translate(-ppm * 0.15, -ppm * 0.1), width: ppm * 0.8, height: ppm * 0.45),
            _p);
      case FeatureKind.mud:
        final top = _y(f.end);
        final cx = _sx(Road.laneCentre(f.lane!));
        _p.color = const Color(0xCC6B4A2B);
        canvas.drawRRect(
          RRect.fromLTRBR(cx - ppm * 1.4, top, cx + ppm * 1.4, y, Radius.circular(ppm)),
          _p,
        );
        _p.color = const Color(0x667E5A35);
        final r = Random(f.x.toInt());
        for (var i = 0; i < 10; i++) {
          canvas.drawCircle(
            Offset(cx + (r.nextDouble() - 0.5) * ppm * 2.4, top + r.nextDouble() * (y - top)),
            ppm * (0.15 + r.nextDouble() * 0.25),
            _p,
          );
        }
      case FeatureKind.works:
        _works(canvas, f, y);
    }
  }

  /// A closed lane: striped barrier at the start, cones along the edge,
  /// broken tarmac inside.
  void _works(Canvas canvas, RoadFeature f, double startY) {
    final ppm = game.ppm;
    final endY = _y(f.end);
    final cx = _sx(Road.laneCentre(f.lane!));
    final half = Road.laneWidth * 0.45 * ppm;

    _p.color = const Color(0xFF3A353F);
    canvas.drawRect(Rect.fromLTRB(cx - half, endY, cx + half, startY), _p);
    _p.color = const Color(0xFF6E6876);
    final r = Random(f.x.toInt());
    for (var i = 0; i < 8; i++) {
      canvas.drawCircle(
        Offset(cx + (r.nextDouble() - 0.5) * half * 1.6, endY + r.nextDouble() * (startY - endY)),
        ppm * (0.2 + r.nextDouble() * 0.3),
        _p,
      );
    }

    // Barrier across the lane where the closure starts.
    final barrier = Rect.fromLTRB(cx - half, startY - ppm * 0.35, cx + half, startY + ppm * 0.35);
    var k = 0;
    for (var x = barrier.left; x < barrier.right; x += ppm * 0.5) {
      _p.color = k.isEven ? const Color(0xFFFF7A1A) : const Color(0xFFF6EBD3);
      canvas.drawRect(Rect.fromLTRB(x, barrier.top, min(barrier.right, x + ppm * 0.5), barrier.bottom), _p);
      k++;
    }

    // Cones along both edges of the closed lane.
    for (var y = startY - ppm * 2; y > endY; y -= ppm * 2.5) {
      for (final edge in [cx - half, cx + half]) {
        _p.color = const Color(0xFFFF7A1A);
        canvas.drawCircle(Offset(edge, y), ppm * 0.28, _p);
        _p.color = const Color(0xFFF6EBD3);
        canvas.drawCircle(Offset(edge, y), ppm * 0.12, _p);
      }
    }
  }

  void _crossing(Canvas canvas, Crossing c) {
    final ppm = game.ppm;
    final y = _y(c.x);
    // Gaps in both walls so people can cross.
    _p.color = _verge;
    for (final sign in [-1.0, 1.0]) {
      final a = _sx(sign * Road.halfWidth);
      final b = _sx(sign * (Road.halfWidth + Road.wall));
      canvas.drawRect(Rect.fromLTRB(min(a, b), y - ppm * 1.3, max(a, b), y + ppm * 1.3), _p);
    }
    _p.color = _white.withValues(alpha: 0.9);
    for (var x = _sx(-Road.halfWidth) + 6; x < _sx(Road.halfWidth) - 6; x += ppm * 0.9) {
      canvas.drawRect(Rect.fromLTRB(x, y - ppm * 1.2, x + ppm * 0.45, y + ppm * 1.2), _p);
    }

    final lateral = game.pedestrianLateral(c);
    if (lateral == null) return;
    final at = Offset(_sx(lateral), y);
    final step = sin(game.elapsed * 9) * ppm * 0.12;
    _p.color = const Color(0xFF3E6FB0);
    canvas.drawOval(Rect.fromCenter(center: at, width: ppm * 0.9, height: ppm * 0.5), _p);
    _p.color = const Color(0xFF2B2B40);
    canvas.drawCircle(at.translate(-ppm * 0.15, step), ppm * 0.1, _p);
    canvas.drawCircle(at.translate(ppm * 0.15, -step), ppm * 0.1, _p);
    _p.color = const Color(0xFF3B2414);
    canvas.drawCircle(at, ppm * 0.22, _p);
  }

  void _signal(Canvas canvas, TrafficSignal s) {
    final ppm = game.ppm;
    final y = _y(s.x);
    final light = s.lightAt(game.elapsed);

    _p.color = _white;
    canvas.drawRect(Rect.fromLTRB(_sx(-Road.halfWidth) + 4, y - 3, _sx(Road.halfWidth) - 4, y + 3), _p);

    final colour = switch (light) {
      SignalLight.green => const Color(0xFF3DDC84),
      SignalLight.yellow => const Color(0xFFFFC23D),
      SignalLight.red => const Color(0xFFFF4D3D),
    };

    // Overhead gantry spanning the road, a light over every lane.
    final beamY = y - ppm * 1.4;
    _p.color = const Color(0xFF2A2A30);
    const span = Road.halfWidth + Road.wall;
    canvas.drawRect(Rect.fromLTRB(_sx(-span), beamY - ppm * 0.12, _sx(span), beamY + ppm * 0.12), _p);
    for (var lane = 0; lane < Road.lanes; lane++) {
      final head = Offset(_sx(Road.laneCentre(lane)), beamY);
      _p.color = const Color(0xFF2A2A30);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: head, width: ppm * 1.5, height: ppm * 0.7), Radius.circular(ppm * 0.2)),
        _p,
      );
      _p.color = colour.withValues(alpha: 0.35);
      canvas.drawCircle(head, ppm * 0.7, _p);
      _p.color = colour;
      canvas.drawCircle(head, ppm * 0.26, _p);
    }
  }

  /// Shops, trees, tiles or rocks along both verges, depending on the city.
  /// Placed from a fixed seed so a level always looks the same.
  void _scenery(Canvas canvas) {
    const spacing = 7.0;
    final seed = game.level.seed;
    final (from, to) = _span;
    final ppm = game.ppm;
    for (var i = (from / spacing).floor(); i * spacing < to; i++) {
      final along = i * spacing;
      if (game.layout.signals.any((s) => (s.x - along).abs() < TeaTiltGame.chowkHalf + 3)) continue;
      for (final side in const [-1, 1]) {
        if (side == 1 && theme.hasWater) continue;
        final r = Random(seed ^ (i * 92821 + side * 31));
        if (r.nextDouble() < 0.25) continue;
        final colour = theme.sceneryColours[r.nextInt(theme.sceneryColours.length)];
        final across = side * (Road.halfWidth + Road.wall + 0.9 + r.nextDouble() * 0.6);
        final jitter = (r.nextDouble() - 0.5) * 3;
        // Inside a tight bend the verge is too narrow for anything.
        final k = _track.curvature(along);
        if (k != 0 && k.sign == side.sign && 1 / k.abs() < 20) continue;
        final at = along + jitter;
        if (!_onScreen(at, 4)) continue;
        _frame(canvas, at, () => _sceneryItem(canvas, Offset(_sx(across), 0), side, colour, r, ppm));
      }
    }
  }

  void _sceneryItem(Canvas canvas, Offset at, int side, Color colour, Random r, double ppm) {
    final shadow = Paint()..color = const Color(0x44000000);
    switch (theme.scenery) {
      case Scenery.shops:
        // Striped shop awning seen from above.
        final rect = Rect.fromCenter(center: at, width: ppm * 2.2, height: ppm * (3 + r.nextDouble() * 2));
        canvas.drawRect(rect.shift(Offset(side * ppm * 0.15, ppm * 0.2)), shadow);
        _p.color = colour;
        canvas.drawRect(rect, _p);
        _p.color = const Color(0xCCF2E9D8);
        for (var y = rect.top; y < rect.bottom; y += ppm * 0.8) {
          canvas.drawRect(Rect.fromLTWH(rect.left, y, rect.width, ppm * 0.35), _p);
        }
      case Scenery.palms:
        canvas.drawCircle(at.translate(ppm * 0.2, ppm * 0.3), ppm * 1.1, shadow);
        _p.color = colour;
        for (var k = 0; k < 7; k++) {
          final a = k / 7 * pi * 2 + r.nextDouble() * 0.3;
          final tip = at + Offset(cos(a), sin(a)) * ppm * 1.3;
          final path = Path()
            ..moveTo(at.dx, at.dy)
            ..quadraticBezierTo(at.dx + cos(a + 0.4) * ppm * 0.8, at.dy + sin(a + 0.4) * ppm * 0.8, tip.dx, tip.dy)
            ..quadraticBezierTo(at.dx + cos(a - 0.3) * ppm * 0.6, at.dy + sin(a - 0.3) * ppm * 0.6, at.dx, at.dy);
          canvas.drawPath(path, _p);
        }
        _p.color = const Color(0xFF7A5A32);
        canvas.drawCircle(at, ppm * 0.2, _p);
      case Scenery.trees:
        final radius = ppm * (0.9 + r.nextDouble() * 0.5);
        canvas.drawCircle(at.translate(ppm * 0.25, ppm * 0.35), radius, shadow);
        _p.color = colour;
        canvas.drawCircle(at, radius, _p);
        _p.color = const Color(0x33FFFFFF);
        canvas.drawCircle(at.translate(-radius * 0.3, -radius * 0.3), radius * 0.45, _p);
      case Scenery.tiles:
        // Multani blue-tile panels: a white square with a blue star.
        final rect = Rect.fromCenter(center: at, width: ppm * 1.6, height: ppm * 1.6);
        _p.color = const Color(0xFFF1EEE6);
        canvas.drawRect(rect, _p);
        _p.color = colour;
        canvas.drawRect(
            rect.deflate(ppm * 0.08),
            _p
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
        _p.style = PaintingStyle.fill;
        final star = Path();
        for (var k = 0; k < 16; k++) {
          final a = k / 16 * pi * 2;
          final rad = (k.isEven ? 0.6 : 0.3) * ppm;
          final pt = rect.center + Offset(cos(a), sin(a)) * rad;
          k == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
        }
        canvas.drawPath(star..close(), _p);
      case Scenery.stalls:
        // Fruit cart: a wooden tray piled with round fruit.
        final cart = Rect.fromCenter(center: at, width: ppm * 1.6, height: ppm * 2.4);
        canvas.drawRect(cart.shift(Offset(ppm * 0.15, ppm * 0.2)), shadow);
        _p.color = const Color(0xFF7A5232);
        canvas.drawRect(cart, _p);
        for (var k = 0; k < 9; k++) {
          _p.color = theme.sceneryColours[(k + r.nextInt(3)) % theme.sceneryColours.length];
          canvas.drawCircle(
              Offset(cart.left + ppm * (0.35 + (k % 3) * 0.45), cart.top + ppm * (0.45 + (k ~/ 3) * 0.75)),
              ppm * 0.2,
              _p);
        }
      case Scenery.rocks:
        for (var k = 0; k < 3; k++) {
          final c = at + Offset((r.nextDouble() - 0.5) * ppm * 1.4, (r.nextDouble() - 0.5) * ppm * 1.8);
          final size = ppm * (0.4 + r.nextDouble() * 0.5);
          canvas.drawOval(Rect.fromCenter(center: c.translate(3, 4), width: size * 2, height: size * 1.5), shadow);
          _p.color = colour;
          canvas.drawOval(Rect.fromCenter(center: c, width: size * 2, height: size * 1.5), _p);
          _p.color = const Color(0x22FFFFFF);
          canvas.drawOval(
              Rect.fromCenter(center: c.translate(-size * 0.3, -size * 0.25), width: size, height: size * 0.6), _p);
        }
      case Scenery.houses:
        // Flat roofs from above: parapet, a water tank and a stair room.
        final w = ppm * (2.2 + r.nextDouble() * 0.8);
        final h = ppm * (2.6 + r.nextDouble() * 1.6);
        final roof = Rect.fromCenter(center: at, width: w, height: h);
        canvas.drawRect(roof.shift(Offset(side * ppm * 0.2, ppm * 0.25)), shadow);
        _p.color = colour;
        canvas.drawRect(roof, _p);
        _p
          ..color = const Color(0x33000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = ppm * 0.12;
        canvas.drawRect(roof.deflate(ppm * 0.06), _p);
        _p.style = PaintingStyle.fill;
        _p.color = const Color(0xFF2A2A30);
        canvas.drawCircle(roof.topLeft + Offset(ppm * 0.55, ppm * 0.55), ppm * 0.3, _p);
        _p.color = const Color(0x22000000);
        canvas.drawRect(Rect.fromLTWH(roof.right - ppm * 1.0, roof.bottom - ppm * 0.9, ppm * 0.7, ppm * 0.6), _p);
      case Scenery.fields:
        // Rows of crops running alongside the road.
        final field = Rect.fromCenter(center: at, width: ppm * 2.6, height: ppm * 6.5);
        _p.color = const Color(0xFF8A6E4A);
        canvas.drawRect(field, _p);
        _p.color = colour;
        for (var x = field.left + ppm * 0.15; x < field.right; x += ppm * 0.45) {
          canvas.drawRect(Rect.fromLTWH(x, field.top, ppm * 0.25, field.height), _p);
        }
      case Scenery.pines:
        final radius = ppm * (0.8 + r.nextDouble() * 0.4);
        canvas.drawCircle(at.translate(ppm * 0.25, ppm * 0.35), radius, shadow);
        for (var k = 3; k >= 1; k--) {
          _p.color = Color.lerp(colour, const Color(0xFF0F2A16), (3 - k) * 0.15)!;
          final star = Path();
          for (var j = 0; j < 16; j++) {
            final a = j / 16 * pi * 2;
            final rad = radius * k / 3 * (j.isEven ? 1 : 0.7);
            final pt = at + Offset(cos(a), sin(a)) * rad;
            j == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
          }
          canvas.drawPath(star..close(), _p);
        }
        // A little snow on top.
        _p.color = const Color(0xDDF4F6F4);
        canvas.drawCircle(at.translate(-radius * 0.15, -radius * 0.15), radius * 0.22, _p);
    }
  }

  /// The delivery point: the road carries on, with a chequered finish line
  /// across all three lanes, a banner on two poles and the customer's chai
  /// stall waiting on the verge.
  void _finishLine(Canvas canvas) {
    final ppm = game.ppm;
    final left = _sx(-Road.halfWidth);
    final right = _sx(Road.halfWidth);
    final y = _y(game.finishX);

    // Chequered band across the road.
    final band = Rect.fromLTRB(left, y - ppm * 0.9, right, y + ppm * 0.9);
    _p.color = const Color(0xFFF7F3EA);
    canvas.drawRect(band, _p);
    _p.color = const Color(0xFF1C1A20);
    final cell = ppm * 0.45;
    var row = 0;
    for (var cy = band.top; cy < band.bottom - 1; cy += cell, row++) {
      for (var cx = band.left + (row.isOdd ? cell : 0); cx < band.right; cx += cell * 2) {
        canvas.drawRect(Rect.fromLTRB(cx, cy, min(cx + cell, band.right), min(cy + cell, band.bottom)), _p);
      }
    }

    // Poles on both walls and the banner between them.
    final thick = Road.wall * ppm;
    final bannerY = y - ppm * 2.2;
    for (final px in [left - thick / 2, right + thick / 2]) {
      _p.color = const Color(0x44000000);
      canvas.drawCircle(Offset(px + 3, bannerY + 4), ppm * 0.35, _p);
      _p.color = const Color(0xFFD9A94A);
      canvas.drawCircle(Offset(px, bannerY), ppm * 0.35, _p);
    }
    final banner = Rect.fromLTRB(left - thick / 2, bannerY - ppm * 0.7, right + thick / 2, bannerY + ppm * 0.7);
    _p.color = const Color(0x55000000);
    canvas.drawRRect(RRect.fromRectAndRadius(banner.shift(const Offset(4, 6)), Radius.circular(ppm * 0.3)), _p);
    _p.color = const Color(0xFF6E1430);
    canvas.drawRRect(RRect.fromRectAndRadius(banner, Radius.circular(ppm * 0.3)), _p);
    _p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = const Color(0xFFD9A94A);
    canvas.drawRRect(RRect.fromRectAndRadius(banner.deflate(3), Radius.circular(ppm * 0.25)), _p);
    _p.style = PaintingStyle.fill;

    _finishText ??= TextPainter(
      text: TextSpan(
        text: 'FINISH  ·  CHAI DELIVERY',
        style: TextStyle(
          fontFamily: 'LilitaOne',
          fontSize: ppm * 0.75,
          color: const Color(0xFFFFD86B),
          letterSpacing: 1.2,
        ),
      ),
    )
      ..textDirection = TextDirection.ltr
      ..layout();
    final text = _finishText!;
    canvas.save();
    canvas.translate(banner.center.dx, banner.center.dy);
    final fit = min(1.0, (banner.width - ppm) / text.width);
    canvas.scale(fit);
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    canvas.restore();

    // The customer's chai stall just past the line on the left verge.
    final stall =
        Rect.fromCenter(center: Offset(left - thick - ppm * 1.1, y - ppm * 4), width: ppm * 2.0, height: ppm * 2.6);
    _p.color = const Color(0x44000000);
    canvas.drawRect(stall.shift(const Offset(4, 5)), _p);
    _p.color = const Color(0xFFD64545);
    canvas.drawRect(stall, _p);
    _p.color = const Color(0xFFF2E9D8);
    for (var sy = stall.top; sy < stall.bottom; sy += ppm * 0.7) {
      canvas.drawRect(Rect.fromLTWH(stall.left, sy, stall.width, ppm * 0.3), _p);
    }
  }

  TextPainter? _finishText;
}
