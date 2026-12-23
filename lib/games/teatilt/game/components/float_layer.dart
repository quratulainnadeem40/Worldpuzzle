import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../hud_state.dart';
import '../teatilt_game.dart';

/// A short message that rises from the rider and fades, instead of a box
/// in the middle of the screen.
class FloatText {
  FloatText(this.text, this.tone);
  final String text;
  final Tone tone;
  double age = 0;

  /// Bad news stays a little longer so it can be read.
  double get life => tone == Tone.bad ? 1.7 : 1.1;
}

class FloatLayer extends Component {
  FloatLayer(this.game, {super.priority});

  final TeaTiltGame game;

  static const _colours = {
    Tone.good: Color(0xFFFFD86B),
    Tone.info: Color(0xFFF6EBD3),
    Tone.warn: Color(0xFFFFB27A),
    Tone.bad: Color(0xFFFF7A6B),
  };

  @override
  void render(Canvas canvas) {
    final base = game.toScreen(game.bikeCentre, game.lateral);
    var stack = 0;
    for (final f in game.floats.reversed) {
      final t = (f.age / f.life).clamp(0.0, 1.0);
      final fade = t < 0.75 ? 1.0 : 1 - (t - 0.75) / 0.25;
      final pop = t < 0.12 ? 0.7 + t / 0.12 * 0.3 : 1.0;
      final painter = TextPainter(
        text: TextSpan(
          text: f.text,
          style: TextStyle(
            fontFamily: 'LilitaOne',
            fontSize: (f.tone == Tone.bad ? 21 : 20) * pop,
            color: (_colours[f.tone] ?? const Color(0xFFFFFFFF)).withValues(alpha: fade),
            shadows: [Shadow(color: Color.fromRGBO(0, 0, 0, 0.7 * fade), blurRadius: 4, offset: const Offset(0, 2))],
          ),
        ),
      )
        ..textDirection = TextDirection.ltr
        ..layout();
      // Close above the rider and only rising a little, so the road
      // further ahead stays visible.
      final y = base.dy - game.ppm * 1.9 - t * 22 - stack * 24;
      painter.paint(canvas, Offset(base.dx - painter.width / 2, y));
      stack++;
    }
  }
}
