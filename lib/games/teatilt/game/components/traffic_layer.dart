import 'dart:ui';

import 'package:flame/components.dart';

import '../../core/sprites.dart';
import '../../data/bikes.dart';
import '../../data/wardrobe.dart';
import '../level_layout.dart';
import '../teatilt_game.dart';

/// Every vehicle on the road, seen from above and pointing up the screen,
/// drawn from the lit sprites in assets/sprites.
class TrafficLayer extends Component {
  TrafficLayer(this.game, {super.priority});

  final TeaTiltGame game;
  final _p = Paint();

  static const _cars = ['car_blue', 'car_red', 'car_white', 'car_taxi', 'car_green'];
  static const _bikeColours = [Color(0xFFB33A3A), Color(0xFF1F4E8C), Color(0xFF111111), Color(0xFF6B6B70)];
  static const _riderBikes = [Bikes.sawari, Bikes.shehri, Bikes.ghazi];

  String? _sprite(VehicleKind kind, int seed) => switch (kind) {
        VehicleKind.car => _cars[seed % _cars.length],
        VehicleKind.bus => 'bus',
        VehicleKind.truck => 'truck',
        VehicleKind.rickshaw => 'rickshaw',
        VehicleKind.qingqi => 'qingqi',
        VehicleKind.bicycle => 'bicycle',
        VehicleKind.motorbike => null,
      };

  @override
  void render(Canvas canvas) {
    final ppm = game.ppm;
    final blink = (game.elapsed * 3).floor().isEven;

    for (final v in game.vehicles) {
      final centre = game.toScreen(v.x, v.lateral);
      final len = v.kind.length * ppm;
      final wid = v.kind.width * ppm;
      if (centre.dy < -len || centre.dy > game.size.y + len || centre.dx < -len || centre.dx > game.size.x + len) {
        continue;
      }
      final seed = identityHashCode(v);

      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      // A slight yaw while changing lanes sells the movement.
      canvas.rotate(game.screenAngle(v.x) + (v.targetLateral - v.lateral).clamp(-1.0, 1.0) * 0.12);

      final name = _sprite(v.kind, seed);
      if (name == null) {
        // Other motorbikes reuse the player's bike sprites with a random rider.
        final bike = _riderBikes[seed % _riderBikes.length];
        final look = RiderLook(
          skin: seed % Wardrobe.skins.length,
          outfit: (seed ~/ 7) % Wardrobe.outfits.length,
          accent: (seed ~/ 3) % Wardrobe.accents.length,
          headwear: const [Headwear.helmet, Headwear.cap, Headwear.none, Headwear.topi][(seed ~/ 11) % 4],
        );
        Sprites.drawBike(canvas, Sprites.bikeRect(Offset.zero, ppm * v.kind.length / 1.94), bike,
            _bikeColours[(seed ~/ 5) % _bikeColours.length],
            rider: look);
      } else {
        final sprite = Sprites.vehicle(name);
        if (sprite != null) {
          final (sheet, body) = sprite;
          final scale = v.kind.length / body;
          Sprites.draw(
              canvas,
              sheet.image,
              Rect.fromCenter(
                  center: Offset.zero, width: sheet.widthM * scale * ppm, height: sheet.lengthM * scale * ppm));
        }
      }

      final braking = v.speed < v.cruise * 0.6;
      if (braking) {
        _p.color = const Color(0xCCFF3B30);
        for (final s in const [-1.0, 1.0]) {
          canvas.drawCircle(Offset(s * wid * 0.36, len / 2 - ppm * 0.12), ppm * 0.2, _p);
        }
      }
      if (v.indicator != 0 && blink) {
        _p.color = const Color(0xFFFFA726);
        final x = v.indicator * wid * 0.47;
        canvas.drawCircle(Offset(x, -len / 2 + ppm * 0.15), ppm * 0.17, _p);
        canvas.drawCircle(Offset(x, len / 2 - ppm * 0.15), ppm * 0.17, _p);
      }
      canvas.restore();
    }
  }
}
