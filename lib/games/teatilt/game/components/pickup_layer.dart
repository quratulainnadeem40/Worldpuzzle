import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../core/sprites.dart';
import '../level_layout.dart';
import '../teatilt_game.dart';

/// Coins, magnets and lightning bolts lying on the road. Coins spin, power
/// ups bob and glow so they read at a glance.
class PickupLayer extends Component {
  PickupLayer(this.game, {super.priority});

  final TeaTiltGame game;
  final _ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  @override
  void render(Canvas canvas) {
    final ppm = game.ppm;
    final t = game.elapsed;

    for (final p in game.layout.pickups) {
      if (p.taken) continue;
      final at = game.toScreen(p.x, p.lateral);
      if (at.dy < -ppm * 2) continue;
      if (at.dy > game.size.y + ppm * 2) continue;

      switch (p.kind) {
        case PickupKind.coin:
          final size = ppm * 0.75;
          // Spinning coin: squash horizontally like it is turning.
          final spin = cos(t * 5 + p.x * 0.7).abs() * 0.75 + 0.25;
          Sprites.draw(canvas, Sprites.coin, Rect.fromCenter(center: at, width: size * spin, height: size));
        case PickupKind.magnet:
        case PickupKind.bolt:
          final bob = sin(t * 4 + p.x) * ppm * 0.08;
          final size = ppm * 1.25;
          final pulse = 0.5 + 0.5 * sin(t * 6);
          _ring.color = (p.kind == PickupKind.magnet ? const Color(0xFFFF6B6B) : const Color(0xFFFFB347))
              .withValues(alpha: 0.35 + 0.35 * pulse);
          canvas.drawCircle(at, size * (0.55 + 0.08 * pulse), _ring);
          Sprites.draw(
            canvas,
            p.kind == PickupKind.magnet ? Sprites.magnet : Sprites.bolt,
            Rect.fromCenter(center: at.translate(0, bob), width: size, height: size),
          );
      }
    }

    // Magnet field around the rider while it lasts.
    if (game.magnetActive) {
      final c = game.toScreen(game.bikeCentre, game.lateral);
      final r = ppm * (2.2 + 0.25 * sin(t * 8));
      _ring.color = const Color(0x55FF6B6B);
      canvas.drawCircle(c, r, _ring);
    }
  }
}
