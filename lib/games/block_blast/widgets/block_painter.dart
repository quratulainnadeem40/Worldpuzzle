import 'package:flutter/material.dart';

import '../services/storage.dart';
import '../game/themes.dart';
import '../theme.dart';

/// Pre-computed bevel colours for one gem.
class _Gem {
  final Color top, left, right, bot, faceA, faceB;
  _Gem(Color c)
      : top = P.shade(c, 0.55),
        left = P.shade(c, 0.3),
        right = P.shade(c, -0.22),
        bot = P.shade(c, -0.4),
        faceA = P.shade(c, 0.18),
        faceB = P.shade(c, -0.05);
}

final Map<String, List<_Gem?>> _gemCache = {};

/// Bevel colours for a theme (worked out once per theme).
List<_Gem?> _gemsOf(GameTheme t) => _gemCache.putIfAbsent(t.id, () {
      final b = P.blockOf(t);
      return [for (var i = 0; i < b.length; i++) i == 0 ? null : _Gem(b[i])];
    });
final Map<String, TextPainter> _textCache = {};

Color _a(Color c, double alpha) {
  if (alpha >= 1) return c;
  final v = (alpha * 255).round();
  return c.withAlpha(v < 0 ? 0 : (v > 255 ? 255 : v));
}

TextPainter _text(String t, double size, Color color, {Color? glow}) {
  final key = '$t|${size.toStringAsFixed(1)}|${color.hashCode}|${glow?.hashCode}';
  return _textCache.putIfAbsent(key, () {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: lil(size, color: color, shadows: glow == null ? null : [Shadow(color: glow, blurRadius: 8)], height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return tp;
  });
}

/// Draws a beveled 3D gem block: light top and left edges, dark right and bottom edges,
/// a gradient face and a glossy highlight.
void paintBlock(
  Canvas canvas,
  double x,
  double y,
  double s,
  int k, {
  double? height,
  double alpha = 1,
  bool symbols = true,
  GameTheme? theme,
}) {
  final gems = _gemsOf(theme ?? P.th);
  if (k <= 0 || k >= gems.length) return;
  final hh = height ?? s;
  final ref = s < hh ? s : hh;
  final g = gems[k]!;
  final b = ref * 0.14;
  final rect = Rect.fromLTWH(x, y, s, hh);
  canvas.save();
  canvas.clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(ref * 0.08)));
  final p = Paint();

  p.color = _a(g.right, alpha);
  canvas.drawRect(rect, p);

  p.color = _a(g.top, alpha);
  canvas.drawPath(
      Path()
        ..moveTo(x, y)
        ..lineTo(x + s, y)
        ..lineTo(x + s - b, y + b)
        ..lineTo(x + b, y + b)
        ..close(),
      p);

  p.color = _a(g.left, alpha);
  canvas.drawPath(
      Path()
        ..moveTo(x, y)
        ..lineTo(x + b, y + b)
        ..lineTo(x + b, y + hh - b)
        ..lineTo(x, y + hh)
        ..close(),
      p);

  p.color = _a(g.bot, alpha);
  canvas.drawPath(
      Path()
        ..moveTo(x, y + hh)
        ..lineTo(x + b, y + hh - b)
        ..lineTo(x + s - b, y + hh - b)
        ..lineTo(x + s, y + hh)
        ..close(),
      p);

  final face = Rect.fromLTWH(x + b, y + b, s - 2 * b, hh - 2 * b);
  canvas.drawRect(
    face,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: const Alignment(0.2, 1),
        colors: [_a(g.faceA, alpha), _a(g.faceB, alpha)],
      ).createShader(face),
  );

  // Crisp corner facet highlight (Block Blast faceted jewel look)
  p.color = Color.fromRGBO(255, 255, 255, 0.34 * alpha);
  canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x + b * 1.25, y + b * 1.25, (s - 2 * b) * 0.36, hh * 0.07), Radius.circular(ref * 0.03)), p);
  p.color = Color.fromRGBO(255, 255, 255, 0.14 * alpha);
  canvas.drawRect(Rect.fromLTWH(x + b * 1.25, y + b * 1.25, ref * 0.08, (hh - 2 * b) * 0.34), p);
  canvas.restore();

  if (symbols && alpha >= 1 && settings.cb && k <= 7 && ref >= 18) {
    final tp = _text(P.symbol[k], ref * 0.4, const Color(0x73000000));
    tp.paint(canvas, Offset(x + (s - tp.width) / 2, y + (hh - tp.height) / 2));
  }
}

/// Time bomb (with its countdown) and lucky star blocks.
void paintSpecial(Canvas canvas, double x, double y, double s, int k, {double? height, String label = '', double alpha = 1}) {
  final hh = height ?? s;
  final ref = s < hh ? s : hh;
  paintBlock(canvas, x, y, s, k, height: hh, alpha: alpha, symbols: false);
  if (alpha < 1) return;
  if (k == 9 && label.isNotEmpty) {
    final tp = _text(label, ref * 0.5, Colors.white, glow: P.danger);
    tp.paint(canvas, Offset(x + (s - tp.width) / 2, y + (hh - tp.height) / 2));
  } else if (k == 10) {
    final tp = _text('★', ref * 0.6, Colors.white, glow: const Color(0xCC963C00));
    tp.paint(canvas, Offset(x + (s - tp.width) / 2, y + (hh - tp.height) / 2));
  }
}

/// A single 3D block as a widget (logo row, small decorations).
class BlockWidget extends StatelessWidget {
  final int k;
  final double size;
  final GameTheme? theme;
  const BlockWidget(this.k, {super.key, this.size = 26, this.theme});

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _OneBlock(k, theme ?? P.th));
}

class _OneBlock extends CustomPainter {
  final int k;
  final GameTheme theme;
  const _OneBlock(this.k, this.theme);

  @override
  void paint(Canvas canvas, Size size) => paintBlock(canvas, 0, 0, size.width, k, symbols: false, theme: theme);

  @override
  bool shouldRepaint(covariant _OneBlock old) => old.k != k || old.theme.id != theme.id;
}

/// Call after the game fonts finish loading so cached labels re-measure with the real font.
void clearTextCache() => _textCache.clear();

/// Cached text label for canvas drawing (HOLD, etc.).
TextPainter canvasLabel(String t, TextStyle style) {
  final key = 'L|$t|${style.fontSize}|${style.color.hashCode}|${style.fontFamily}';
  return _textCache.putIfAbsent(key, () => TextPainter(text: TextSpan(text: t, style: style), textDirection: TextDirection.ltr)..layout());
}
