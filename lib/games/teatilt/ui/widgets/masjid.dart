import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/cities.dart';

/// Front elevation of a masjid, drawn in code so every city gets its own
/// landmark without shipping images. [glow] lights the windows for night.
class MasjidPainter extends CustomPainter {
  const MasjidPainter(this.style, {this.tint, this.glow = false});

  final MasjidStyle style;

  /// Draws the whole building in one colour, for silhouettes.
  final Color? tint;
  final bool glow;

  static const _sandstone = Color(0xFFB5543A);
  static const _sandstoneDark = Color(0xFF8E3B2A);
  static const _marble = Color(0xFFF4EEE2);
  static const _marbleShade = Color(0xFFD9CFBC);
  static const _gold = Color(0xFFD9A94A);
  static const _brick = Color(0xFFA0643C);
  static const _tile = Color(0xFF2F64B0);
  static const _green = Color(0xFF2E7D5B);

  Paint _fill(Color c) => Paint()..color = tint ?? c;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case MasjidStyle.badshahi:
        _badshahi(canvas, size);
      case MasjidStyle.faisal:
        _faisal(canvas, size);
      case MasjidStyle.whiteDome:
        _whiteDome(canvas, size);
      case MasjidStyle.octagon:
        _octagon(canvas, size);
      case MasjidStyle.mahabat:
        _mahabat(canvas, size);
      case MasjidStyle.hill:
        _hill(canvas, size);
    }
  }

  // ------------------------------------------------------------ building bits

  /// Onion dome sitting on [base], [w] wide, with a finial.
  void _dome(Canvas c, Offset base, double w, Color colour, {double height = 1.0}) {
    final h = w * 0.95 * height;
    final path = Path()
      ..moveTo(base.dx - w / 2, base.dy)
      ..cubicTo(base.dx - w * 0.62, base.dy - h * 0.55, base.dx - w * 0.2, base.dy - h * 0.8, base.dx, base.dy - h)
      ..cubicTo(base.dx + w * 0.2, base.dy - h * 0.8, base.dx + w * 0.62, base.dy - h * 0.55, base.dx + w / 2, base.dy)
      ..close();
    c.drawPath(path, _fill(colour));
    c.drawRect(
        Rect.fromCenter(center: base.translate(0, -h - w * 0.08), width: w * 0.05, height: w * 0.18), _fill(_gold));
    c.drawCircle(base.translate(0, -h - w * 0.18), w * 0.045, _fill(_gold));
    // Drum under the dome.
    c.drawRect(Rect.fromLTRB(base.dx - w * 0.45, base.dy, base.dx + w * 0.45, base.dy + w * 0.12), _fill(_marbleShade));
  }

  void _minaret(Canvas c, double x, double top, double bottom, double w, Color body, Color cap) {
    c.drawRect(Rect.fromLTRB(x - w / 2, top + w, x + w / 2, bottom), _fill(body));
    // Balconies.
    for (final f in [0.3, 0.6]) {
      final y = top + (bottom - top) * f;
      c.drawRect(Rect.fromLTRB(x - w * 0.75, y, x + w * 0.75, y + w * 0.25), _fill(cap));
    }
    // Chhatri: a little open pavilion and dome on top.
    c.drawRect(Rect.fromLTRB(x - w * 0.7, top + w * 0.4, x + w * 0.7, top + w), _fill(cap));
    _dome(c, Offset(x, top + w * 0.4), w * 1.3, _marble);
  }

  /// Pointed arch opening.
  Path _arch(Rect r) => Path()
    ..moveTo(r.left, r.bottom)
    ..lineTo(r.left, r.top + r.width * 0.5)
    ..quadraticBezierTo(r.left, r.top + r.width * 0.15, r.center.dx, r.top)
    ..quadraticBezierTo(r.right, r.top + r.width * 0.15, r.right, r.top + r.width * 0.5)
    ..lineTo(r.right, r.bottom)
    ..close();

  Color get _opening => glow ? const Color(0xFFFFD98A) : const Color(0xFF5A1E1A);

  // ------------------------------------------------------------------ styles

  void _badshahi(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    final base = h * 0.98;
    final hallTop = h * 0.5;

    c.drawRect(Rect.fromLTRB(w * 0.08, base - h * 0.04, w * 0.92, base), _fill(_sandstoneDark));
    c.drawRect(Rect.fromLTRB(w * 0.17, hallTop, w * 0.83, base - h * 0.04), _fill(_sandstone));

    // Central iwan.
    final iwan = Rect.fromLTRB(w * 0.38, hallTop - h * 0.1, w * 0.62, base - h * 0.04);
    c.drawRect(iwan, _fill(_sandstone));
    c.drawRect(Rect.fromLTRB(iwan.left, iwan.top, iwan.right, iwan.top + h * 0.025), _fill(_marble));
    c.drawPath(_arch(iwan.deflate(w * 0.03).translate(0, h * 0.04)), _fill(_opening));

    // Side arches.
    for (final cx in [0.25, 0.32, 0.68, 0.75]) {
      c.drawPath(_arch(Rect.fromCenter(center: Offset(w * cx, h * 0.76), width: w * 0.045, height: h * 0.22)),
          _fill(_opening));
    }
    // Marble trim along the parapet.
    c.drawRect(Rect.fromLTRB(w * 0.17, hallTop, w * 0.83, hallTop + h * 0.02), _fill(_marble));

    _dome(c, Offset(w * 0.5, hallTop - h * 0.1), w * 0.22, _marble);
    _dome(c, Offset(w * 0.3, hallTop), w * 0.15, _marble);
    _dome(c, Offset(w * 0.7, hallTop), w * 0.15, _marble);

    for (final x in [w * 0.1, w * 0.9]) {
      _minaret(c, x, h * 0.08, base, w * 0.05, _sandstone, _marble);
    }
  }

  void _faisal(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    final base = h * 0.98;

    final tent = Path()
      ..moveTo(w * 0.24, base)
      ..lineTo(w * 0.5, h * 0.38)
      ..lineTo(w * 0.76, base)
      ..close();
    c.drawPath(tent, _fill(_marble));
    final shade = Path()
      ..moveTo(w * 0.5, h * 0.38)
      ..lineTo(w * 0.76, base)
      ..lineTo(w * 0.5, base)
      ..close();
    c.drawPath(shade, _fill(_marbleShade));
    c.drawPath(_arch(Rect.fromLTRB(w * 0.44, h * 0.74, w * 0.56, base)), _fill(_opening));
    c.drawRect(Rect.fromLTRB(w * 0.49, h * 0.3, w * 0.51, h * 0.38), _fill(_gold));

    for (final x in [w * 0.12, w * 0.2, w * 0.8, w * 0.88]) {
      final top = x < w / 2 ? h * (x < w * 0.15 ? 0.06 : 0.12) : h * (x > w * 0.85 ? 0.06 : 0.12);
      c.drawRect(Rect.fromLTRB(x - w * 0.012, top, x + w * 0.012, base), _fill(_marble));
      final tip = Path()
        ..moveTo(x - w * 0.016, top)
        ..lineTo(x, top - h * 0.07)
        ..lineTo(x + w * 0.016, top)
        ..close();
      c.drawPath(tip, _fill(_marbleShade));
    }
  }

  void _whiteDome(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    final base = h * 0.98;
    c.drawRect(Rect.fromLTRB(w * 0.22, h * 0.6, w * 0.78, base), _fill(_marble));
    for (final cx in [0.32, 0.5, 0.68]) {
      c.drawPath(
          _arch(Rect.fromCenter(center: Offset(w * cx, h * 0.82), width: w * 0.08, height: h * 0.26)), _fill(_opening));
    }
    // Shallow, wide dome like Masjid-e-Tooba.
    final dome = Path()
      ..moveTo(w * 0.24, h * 0.6)
      ..quadraticBezierTo(w * 0.5, h * 0.12, w * 0.76, h * 0.6)
      ..close();
    c.drawPath(dome, _fill(_marble));
    c.drawPath(
      Path()
        ..moveTo(w * 0.5, h * 0.36)
        ..quadraticBezierTo(w * 0.7, h * 0.4, w * 0.76, h * 0.6)
        ..lineTo(w * 0.5, h * 0.6)
        ..close(),
      _fill(_marbleShade),
    );
    c.drawCircle(Offset(w * 0.5, h * 0.33), w * 0.012, _fill(_gold));
    for (final x in [w * 0.12, w * 0.88]) {
      _minaret(c, x, h * 0.12, base, w * 0.045, _marble, _marbleShade);
    }
  }

  void _octagon(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    final base = h * 0.98;
    c.drawRect(Rect.fromLTRB(w * 0.26, h * 0.55, w * 0.74, base), _fill(_brick));
    // Blue tile bands, the Multani signature.
    for (final y in [0.62, 0.78, 0.92]) {
      c.drawRect(Rect.fromLTRB(w * 0.26, h * y, w * 0.74, h * y + h * 0.025), _fill(_tile));
    }
    c.drawRect(Rect.fromLTRB(w * 0.33, h * 0.38, w * 0.67, h * 0.56), _fill(_brick));
    c.drawRect(Rect.fromLTRB(w * 0.33, h * 0.46, w * 0.67, h * 0.48), _fill(_tile));
    c.drawPath(_arch(Rect.fromLTRB(w * 0.44, h * 0.7, w * 0.56, base)), _fill(_opening));
    _dome(c, Offset(w * 0.5, h * 0.38), w * 0.3, _marble, height: 0.8);
    for (final x in [w * 0.24, w * 0.76]) {
      c.drawRect(Rect.fromLTRB(x - w * 0.03, h * 0.45, x + w * 0.03, base), _fill(_brick));
      _dome(c, Offset(x, h * 0.45), w * 0.07, _marble);
    }
  }

  void _mahabat(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    final base = h * 0.98;
    c.drawRect(Rect.fromLTRB(w * 0.2, h * 0.55, w * 0.8, base), _fill(_marble));
    final iwan = Rect.fromLTRB(w * 0.4, h * 0.45, w * 0.6, base);
    c.drawRect(iwan, _fill(_marbleShade));
    c.drawPath(_arch(iwan.deflate(w * 0.025).translate(0, h * 0.03)), _fill(_opening));
    for (final cx in [0.28, 0.72]) {
      c.drawPath(
          _arch(Rect.fromCenter(center: Offset(w * cx, h * 0.8), width: w * 0.07, height: h * 0.26)), _fill(_opening));
    }
    _dome(c, Offset(w * 0.5, h * 0.45), w * 0.2, _marble);
    _dome(c, Offset(w * 0.3, h * 0.55), w * 0.13, _marble);
    _dome(c, Offset(w * 0.7, h * 0.55), w * 0.13, _marble);
    for (final x in [w * 0.13, w * 0.87]) {
      _minaret(c, x, h * 0.04, base, w * 0.045, _marble, _gold);
    }
  }

  void _hill(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    final base = h * 0.98;
    final hills = Path()
      ..moveTo(0, base)
      ..quadraticBezierTo(w * 0.25, h * 0.55, w * 0.5, h * 0.78)
      ..quadraticBezierTo(w * 0.75, h * 0.5, w, h * 0.75)
      ..lineTo(w, base)
      ..close();
    c.drawPath(hills, _fill(const Color(0xFF4F6B5C)));
    c.drawRect(Rect.fromLTRB(w * 0.3, h * 0.6, w * 0.7, base), _fill(_marble));
    final roof = Path()
      ..moveTo(w * 0.26, h * 0.6)
      ..lineTo(w * 0.5, h * 0.42)
      ..lineTo(w * 0.74, h * 0.6)
      ..close();
    c.drawPath(roof, _fill(_green));
    c.drawPath(_arch(Rect.fromLTRB(w * 0.45, h * 0.72, w * 0.55, base)), _fill(_opening));
    _minaret(c, w * 0.78, h * 0.22, base, w * 0.04, _marble, _green);
    _dome(c, Offset(w * 0.5, h * 0.44), w * 0.1, _green);
  }

  @override
  bool shouldRepaint(covariant MasjidPainter old) => old.style != style || old.tint != tint || old.glow != glow;
}

/// A faint row of domes and minarets for screen headers.
class SkylinePainter extends CustomPainter {
  const SkylinePainter(this.colour);
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = colour;
    final base = size.height;
    var x = 0.0;
    var i = 0;
    while (x < size.width) {
      final r = Random(i);
      final w = 40 + r.nextDouble() * 50;
      final h = size.height * (0.35 + r.nextDouble() * 0.3);
      canvas.drawRect(Rect.fromLTWH(x, base - h, w, h), p);
      final dome = Path()
        ..moveTo(x + w * 0.2, base - h)
        ..quadraticBezierTo(x + w * 0.5, base - h - w * 0.75, x + w * 0.8, base - h)
        ..close();
      canvas.drawPath(dome, p);
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x + w + 4, base - size.height * 0.9, 6, size.height * 0.9), p);
      }
      x += w + 16;
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant SkylinePainter old) => old.colour != colour;
}
