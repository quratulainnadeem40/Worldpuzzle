import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/puzzle/earth_image_catalog.dart';

class EarthPicturePreview extends StatelessWidget {
  final int stage;

  const EarthPicturePreview({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    final image = EarthImageCatalog.forLevel(stage);
    if (image.assetPath != null) {
      return Image.asset(image.assetPath!, fit: BoxFit.cover);
    }
    return CustomPaint(painter: EarthPicturePainter(stage));
  }
}

class EarthPicturePainter extends CustomPainter {
  final int stage;

  const EarthPicturePainter(this.stage);

  @override
  void paint(Canvas canvas, Size size) {
    _paintScene(canvas, Offset.zero & size, stage);
  }

  @override
  bool shouldRepaint(covariant EarthPicturePainter oldDelegate) =>
      oldDelegate.stage != stage;
}

class EarthPictureSegmentPainter extends CustomPainter {
  final int stage;
  final int rows;
  final int columns;
  final int pieceIndex;
  final double opacity;
  final Color outlineColor;
  final bool paintFallback;

  const EarthPictureSegmentPainter({
    required this.stage,
    required this.rows,
    required this.columns,
    required this.pieceIndex,
    this.opacity = 1,
    this.outlineColor = Colors.white,
    this.paintFallback = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final row = pieceIndex ~/ columns;
    final column = pieceIndex % columns;
    final path = earthJigsawPiecePath(size, row, column, stage, rows, columns);

    if (paintFallback) {
      canvas.save();
      canvas.clipPath(path);
      _paintScene(
        canvas,
        Rect.fromLTWH(
          -column * size.width,
          -row * size.height,
          size.width * columns,
          size.height * rows,
        ),
        stage,
        opacity: opacity,
      );
      canvas.restore();
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = outlineColor.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth =
            math.max(1.2, math.min(size.width, size.height) * 0.035),
    );
  }

  @override
  bool shouldRepaint(covariant EarthPictureSegmentPainter oldDelegate) =>
      oldDelegate.stage != stage ||
      oldDelegate.rows != rows ||
      oldDelegate.columns != columns ||
      oldDelegate.pieceIndex != pieceIndex ||
      oldDelegate.opacity != opacity ||
      oldDelegate.outlineColor != outlineColor ||
      oldDelegate.paintFallback != paintFallback;
}

Path earthJigsawPiecePath(
  Size size,
  int row,
  int column,
  int stage,
  int rows,
  int columns,
) {
  final width = size.width;
  final height = size.height;
  final depth = math.min(width, height) * 0.14;
  final path = Path()..moveTo(0, 0);
  int horizontalEdge(int edgeRow, int edgeColumn) =>
      (edgeRow + edgeColumn + stage).isEven ? 1 : -1;
  int verticalEdge(int edgeRow, int edgeColumn) =>
      (edgeRow * 2 + edgeColumn + stage).isEven ? -1 : 1;

  final topEdge = row == 0 ? 0 : verticalEdge(row - 1, column);
  path.lineTo(width * 0.34, 0);
  if (topEdge != 0) {
    final tab = depth * (topEdge > 0 ? 1 : 0.72);
    path
      ..cubicTo(width * 0.39, 0, width * 0.39, tab, width * 0.5, tab)
      ..cubicTo(width * 0.61, tab, width * 0.61, 0, width * 0.66, 0);
  }
  path.lineTo(width, 0);

  final rightEdge = column == columns - 1 ? 0 : horizontalEdge(row, column);
  path.lineTo(width, height * 0.34);
  if (rightEdge != 0) {
    final tab = depth * (rightEdge > 0 ? 1 : 0.72);
    path
      ..cubicTo(width, height * 0.39, width - tab, height * 0.39, width - tab,
          height * 0.5)
      ..cubicTo(width - tab, height * 0.61, width, height * 0.61, width,
          height * 0.66);
  }
  path.lineTo(width, height);

  final bottomEdge = row == rows - 1 ? 0 : -verticalEdge(row, column);
  path.lineTo(width * 0.66, height);
  if (bottomEdge != 0) {
    final tab = depth * (bottomEdge > 0 ? 1 : 0.72);
    path
      ..cubicTo(width * 0.61, height, width * 0.61, height - tab, width * 0.5,
          height - tab)
      ..cubicTo(width * 0.39, height - tab, width * 0.39, height, width * 0.34,
          height);
  }
  path.lineTo(0, height);

  final leftEdge = column == 0 ? 0 : -horizontalEdge(row, column - 1);
  path.lineTo(0, height * 0.66);
  if (leftEdge != 0) {
    final tab = depth * (leftEdge > 0 ? 1 : 0.72);
    path
      ..cubicTo(0, height * 0.61, tab, height * 0.61, tab, height * 0.5)
      ..cubicTo(tab, height * 0.39, 0, height * 0.39, 0, height * 0.34);
  }
  return path..close();
}

class EarthImageSegment extends StatelessWidget {
  final EarthPuzzleImageSource source;
  final int stage;
  final int rows;
  final int columns;
  final int pieceIndex;
  final double opacity;
  final Color outlineColor;

  const EarthImageSegment({
    super.key,
    required this.source,
    required this.stage,
    required this.rows,
    required this.columns,
    required this.pieceIndex,
    this.opacity = 1,
    this.outlineColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    if (source.assetPath == null) {
      return CustomPaint(
        painter: EarthPictureSegmentPainter(
          stage: stage,
          rows: rows,
          columns: columns,
          pieceIndex: pieceIndex,
          opacity: opacity,
          outlineColor: outlineColor,
        ),
      );
    }

    final row = pieceIndex ~/ columns;
    final column = pieceIndex % columns;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final frame = EarthPictureSegmentPainter(
          stage: stage,
          rows: rows,
          columns: columns,
          pieceIndex: pieceIndex,
          opacity: opacity,
          outlineColor: outlineColor,
          paintFallback: false,
        );
        return CustomPaint(
          foregroundPainter: frame,
          child: ClipPath(
            clipper: _EarthPicturePieceClipper(
              row: row,
              column: column,
              stage: stage,
              rows: rows,
              columns: columns,
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  left: -column * size.width,
                  top: -row * size.height,
                  width: size.width * columns,
                  height: size.height * rows,
                  child: Opacity(
                    opacity: opacity,
                    child: Image.asset(
                      source.assetPath!,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EarthPicturePieceClipper extends CustomClipper<Path> {
  final int row;
  final int column;
  final int stage;
  final int rows;
  final int columns;

  const _EarthPicturePieceClipper({
    required this.row,
    required this.column,
    required this.stage,
    required this.rows,
    required this.columns,
  });

  @override
  Path getClip(Size size) =>
      earthJigsawPiecePath(size, row, column, stage, rows, columns);

  @override
  bool shouldReclip(covariant _EarthPicturePieceClipper oldClipper) =>
      row != oldClipper.row ||
      column != oldClipper.column ||
      stage != oldClipper.stage ||
      rows != oldClipper.rows ||
      columns != oldClipper.columns;
}

void _paintScene(
  Canvas canvas,
  Rect rect,
  int stage, {
  double opacity = 1,
}) {
  if (rect.isEmpty) return;

  final scale = math.min(rect.width / 200, rect.height / 150);
  final left = rect.left + (rect.width - 200 * scale) / 2;
  final top = rect.top + (rect.height - 150 * scale) / 2;

  canvas.save();
  canvas.translate(left, top);
  canvas.scale(scale);

  final palettes = [
    [const Color(0xFFBDEBFF), const Color(0xFF8DD9C2), const Color(0xFF62B96B)],
    [const Color(0xFFFFE6B9), const Color(0xFFFFC5D5), const Color(0xFF79C66E)],
    [const Color(0xFFC9F4FF), const Color(0xFFDBD3FF), const Color(0xFF62B96B)],
    [const Color(0xFFFFD68A), const Color(0xFFFFA45C), const Color(0xFF7DBB56)],
    [const Color(0xFFB8F0FF), const Color(0xFF74D5D1), const Color(0xFF4FAD72)],
    [const Color(0xFFBCEEFF), const Color(0xFF9CD9FF), const Color(0xFF5BA95B)],
    [const Color(0xFFFFE2AF), const Color(0xFFBCEBFF), const Color(0xFF6EB66D)],
    [const Color(0xFFB6E9FF), const Color(0xFFE6D9FF), const Color(0xFF4CA675)],
  ];
  final palette = palettes[(stage - 1).clamp(0, palettes.length - 1)];
  final background = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        palette[0].withValues(alpha: opacity),
        palette[1].withValues(alpha: opacity),
      ],
    ).createShader(const Rect.fromLTWH(0, 0, 200, 150))
    ..color = Colors.white.withValues(alpha: opacity);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 200, 150), background);

  _paintCircle(
    canvas,
    const Offset(165, 27),
    12,
    const Color(0xFFFFD66B),
    opacity,
  );
  _paintCloud(canvas, const Offset(36, 27), opacity);
  _paintCloud(canvas, const Offset(115, 18), opacity * 0.8);
  canvas.drawRect(
    const Rect.fromLTWH(0, 122, 200, 28),
    Paint()..color = palette[2].withValues(alpha: opacity),
  );

  switch (stage) {
    case 1:
      _paintPanda(canvas, const Offset(100, 91), 1, opacity);
      break;
    case 2:
      _paintRabbit(canvas, const Offset(98, 70), 0.8, opacity);
      _paintCarrot(canvas, const Offset(151, 111), 0.7, opacity);
      break;
    case 3:
      _paintButterfly(canvas, const Offset(101, 82), 1.05, opacity);
      _paintFlower(canvas, const Offset(37, 119), 0.75, opacity);
      _paintFlower(canvas, const Offset(166, 119), 0.9, opacity);
      break;
    case 4:
      _paintLion(canvas, const Offset(101, 91), 1, opacity);
      break;
    case 5:
      _paintElephant(canvas, const Offset(98, 91), 1, opacity);
      break;
    case 6:
      _paintParrot(canvas, const Offset(100, 90), 1, opacity);
      break;
    case 7:
      _paintTree(canvas, const Offset(28, 73), 0.75, opacity);
      _paintTree(canvas, const Offset(170, 72), 0.78, opacity);
      _paintPanda(canvas, const Offset(70, 99), 0.58, opacity);
      _paintFox(canvas, const Offset(134, 101), 0.65, opacity);
      break;
    default:
      _paintNatureScene(canvas, opacity);
  }

  canvas.restore();
}

void _paintPanda(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintOval(canvas, const Rect.fromLTWH(-43, 21, 86, 74),
      const Color(0xFF202633), opacity);
  _paintCircle(
      canvas, const Offset(-27, -24), 19, const Color(0xFF202633), opacity);
  _paintCircle(
      canvas, const Offset(27, -24), 19, const Color(0xFF202633), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-43, -48, 86, 76),
      const Color(0xFFFFFBF2), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-30, -20, 24, 31),
      const Color(0xFF202633), opacity);
  _paintOval(canvas, const Rect.fromLTWH(6, -20, 24, 31),
      const Color(0xFF202633), opacity);
  _paintCircle(canvas, const Offset(-18, -6), 5, Colors.white, opacity);
  _paintCircle(canvas, const Offset(18, -6), 5, Colors.white, opacity);
  _paintCircle(
      canvas, const Offset(-17, -6), 2.4, const Color(0xFF10131B), opacity);
  _paintCircle(
      canvas, const Offset(17, -6), 2.4, const Color(0xFF10131B), opacity);
  _paintPath(
      canvas,
      [
        const Offset(-8, 8),
        const Offset(0, 14),
        const Offset(8, 8),
      ],
      const Color(0xFF252A33),
      opacity);
  _paintCircle(
      canvas, const Offset(-28, 11), 6, const Color(0xFFFFA9AE), opacity);
  _paintCircle(
      canvas, const Offset(28, 11), 6, const Color(0xFFFFA9AE), opacity);
  canvas.restore();
}

void _paintRabbit(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintPath(
      canvas,
      [
        const Offset(18, 20),
        const Offset(43, 9),
        const Offset(49, 29),
        const Offset(36, 45),
        const Offset(20, 38),
      ],
      const Color(0xFFFFFBF4),
      opacity);
  _paintOval(canvas, const Rect.fromLTWH(-31, 16, 62, 70),
      const Color(0xFFFFFBF4), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-30, -78, 24, 66),
      const Color(0xFFFFFBF4), opacity);
  _paintOval(canvas, const Rect.fromLTWH(6, -78, 24, 66),
      const Color(0xFFFFFBF4), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-22, -69, 8, 44),
      const Color(0xFFF59BAE), opacity);
  _paintOval(canvas, const Rect.fromLTWH(14, -69, 8, 44),
      const Color(0xFFF59BAE), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-32, -40, 64, 58),
      const Color(0xFFFFFBF4), opacity);
  _paintCircle(
      canvas, const Offset(-14, -17), 4, const Color(0xFF352C38), opacity);
  _paintCircle(
      canvas, const Offset(14, -17), 4, const Color(0xFF352C38), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-10, -5, 20, 15),
      const Color(0xFFFFD8D8), opacity);
  _paintCircle(
      canvas, const Offset(0, -3), 3.5, const Color(0xFFEE829A), opacity);
  _paintLine(canvas, const Offset(0, 0), const Offset(0, 5),
      const Color(0xFF6D4A52), 1.8, opacity);
  _paintLine(canvas, const Offset(-1, 5), const Offset(-6, 8),
      const Color(0xFF6D4A52), 1.6, opacity);
  _paintLine(canvas, const Offset(1, 5), const Offset(6, 8),
      const Color(0xFF6D4A52), 1.6, opacity);
  _paintCircle(
      canvas, const Offset(-20, 80), 12, const Color(0xFFFFFBF4), opacity);
  _paintCircle(
      canvas, const Offset(20, 80), 12, const Color(0xFFFFFBF4), opacity);
  _paintCircle(
      canvas, const Offset(44, 27), 8, const Color(0xFFFFFBF4), opacity);
  canvas.restore();
}

void _paintButterfly(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintOval(canvas, const Rect.fromLTWH(-58, -37, 58, 52),
      const Color(0xFFFF79B7), opacity);
  _paintOval(canvas, const Rect.fromLTWH(0, -37, 58, 52),
      const Color(0xFF7D86FF), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-51, 10, 48, 39),
      const Color(0xFFFFC65C), opacity);
  _paintOval(canvas, const Rect.fromLTWH(3, 10, 48, 39),
      const Color(0xFF4FC9B0), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-7, -34, 14, 83),
      const Color(0xFF47304F), opacity);
  _paintCircle(
      canvas, const Offset(-31, -14), 8, const Color(0xFFFFE690), opacity);
  _paintCircle(
      canvas, const Offset(31, -14), 8, const Color(0xFFFFE690), opacity);
  _paintLine(canvas, const Offset(-3, -33), const Offset(-20, -54),
      const Color(0xFF47304F), 3, opacity);
  _paintLine(canvas, const Offset(3, -33), const Offset(20, -54),
      const Color(0xFF47304F), 3, opacity);
  canvas.restore();
}

void _paintLion(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintCircle(canvas, Offset.zero, 58, const Color(0xFFCE7130), opacity);
  _paintCircle(canvas, Offset.zero, 43, const Color(0xFFFFC45E), opacity);
  _paintCircle(
      canvas, const Offset(-23, -26), 12, const Color(0xFFFFD98A), opacity);
  _paintCircle(
      canvas, const Offset(23, -26), 12, const Color(0xFFFFD98A), opacity);
  _paintCircle(
      canvas, const Offset(-16, -11), 4, const Color(0xFF35251B), opacity);
  _paintCircle(
      canvas, const Offset(16, -11), 4, const Color(0xFF35251B), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-17, 1, 34, 24),
      const Color(0xFFFFE7B8), opacity);
  _paintPath(
      canvas,
      [
        const Offset(-6, 6),
        const Offset(0, 12),
        const Offset(6, 6),
      ],
      const Color(0xFF6F3C2A),
      opacity);
  _paintLine(canvas, const Offset(0, 12), const Offset(0, 21),
      const Color(0xFF6F3C2A), 3, opacity);
  canvas.restore();
}

void _paintElephant(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintOval(canvas, const Rect.fromLTWH(-55, -29, 47, 74),
      const Color(0xFF76BBD1), opacity);
  _paintOval(canvas, const Rect.fromLTWH(8, -29, 47, 74),
      const Color(0xFF76BBD1), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-34, -42, 68, 96),
      const Color(0xFF91D0DE), opacity);
  _paintCircle(
      canvas, const Offset(-14, -12), 4, const Color(0xFF243743), opacity);
  _paintCircle(
      canvas, const Offset(14, -12), 4, const Color(0xFF243743), opacity);
  final trunk = Path()
    ..moveTo(0, -2)
    ..cubicTo(4, 20, -12, 31, -7, 46)
    ..cubicTo(-2, 60, 17, 54, 14, 44);
  canvas.drawPath(
    trunk,
    Paint()
      ..color = const Color(0xFF76BBD1).withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 17
      ..strokeCap = StrokeCap.round,
  );
  _paintPath(
      canvas,
      [
        const Offset(-29, 23),
        const Offset(-22, 38),
        const Offset(-12, 23),
      ],
      const Color(0xFFFFF4D6),
      opacity);
  _paintPath(
      canvas,
      [
        const Offset(12, 23),
        const Offset(22, 38),
        const Offset(30, 23),
      ],
      const Color(0xFFFFF4D6),
      opacity);
  canvas.restore();
}

void _paintParrot(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintPath(
      canvas,
      [
        const Offset(-15, 20),
        const Offset(-50, 77),
        const Offset(-8, 54),
      ],
      const Color(0xFF35A7D7),
      opacity);
  _paintOval(canvas, const Rect.fromLTWH(-33, -30, 65, 87),
      const Color(0xFF37B96B), opacity);
  _paintCircle(
      canvas, const Offset(4, -39), 27, const Color(0xFF4BCB75), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-23, -9, 39, 39),
      const Color(0xFF98D74E), opacity);
  _paintPath(
      canvas,
      [
        const Offset(25, -43),
        const Offset(54, -33),
        const Offset(27, -22),
      ],
      const Color(0xFFFFA83D),
      opacity);
  _paintCircle(canvas, const Offset(12, -46), 5, Colors.white, opacity);
  _paintCircle(
      canvas, const Offset(13, -46), 2.5, const Color(0xFF25313A), opacity);
  _paintLine(canvas, const Offset(-5, 58), const Offset(31, 58),
      const Color(0xFF795438), 6, opacity);
  canvas.restore();
}

void _paintFox(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  final tail = Path()
    ..moveTo(13, 17)
    ..cubicTo(32, 2, 48, 10, 53, 26)
    ..cubicTo(46, 37, 31, 39, 15, 31)
    ..close();
  canvas.drawPath(
    tail,
    Paint()..color = const Color(0xFFE9853E).withValues(alpha: opacity),
  );
  _paintPath(
      canvas,
      [
        const Offset(42, 16),
        const Offset(54, 25),
        const Offset(43, 34),
        const Offset(37, 26),
      ],
      const Color(0xFFFFF0D8),
      opacity);
  _paintOval(canvas, const Rect.fromLTWH(-27, 4, 55, 39),
      const Color(0xFFE9853E), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-11, 22, 23, 19),
      const Color(0xFFFFF0D8), opacity);
  _paintLine(canvas, const Offset(-16, 34), const Offset(-18, 48),
      const Color(0xFFB95D2E), 5, opacity);
  _paintLine(canvas, const Offset(15, 34), const Offset(17, 48),
      const Color(0xFFB95D2E), 5, opacity);
  _paintPath(
      canvas,
      [
        const Offset(-27, -16),
        const Offset(-20, -54),
        const Offset(-2, -28),
      ],
      const Color(0xFFE9853E),
      opacity);
  _paintPath(
      canvas,
      [
        const Offset(-22, -18),
        const Offset(-19, -46),
        const Offset(-5, -25),
      ],
      const Color(0xFFC86435),
      opacity);
  _paintPath(
      canvas,
      [
        const Offset(2, -28),
        const Offset(21, -54),
        const Offset(28, -15),
      ],
      const Color(0xFFE9853E),
      opacity);
  _paintPath(
      canvas,
      [
        const Offset(5, -25),
        const Offset(20, -47),
        const Offset(24, -16),
      ],
      const Color(0xFFC86435),
      opacity);
  _paintOval(canvas, const Rect.fromLTWH(-29, -31, 58, 60),
      const Color(0xFFE9853E), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-17, -3, 34, 24),
      const Color(0xFFFFF0D8), opacity);
  _paintCircle(
      canvas, const Offset(-11, -12), 3.5, const Color(0xFF312A2A), opacity);
  _paintCircle(
      canvas, const Offset(11, -12), 3.5, const Color(0xFF312A2A), opacity);
  _paintCircle(canvas, const Offset(0, 3), 4, const Color(0xFF312A2A), opacity);
  _paintLine(canvas, const Offset(0, 7), const Offset(0, 12),
      const Color(0xFF6D3B31), 1.8, opacity);
  _paintLine(canvas, const Offset(-1, 12), const Offset(-6, 15),
      const Color(0xFF6D3B31), 1.6, opacity);
  _paintLine(canvas, const Offset(1, 12), const Offset(6, 15),
      const Color(0xFF6D3B31), 1.6, opacity);
  canvas.restore();
}

void _paintTree(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintRect(canvas, const Rect.fromLTWH(-6, 14, 12, 60),
      const Color(0xFF805238), opacity);
  _paintCircle(
      canvas, const Offset(0, -4), 27, const Color(0xFF3FAE69), opacity);
  _paintCircle(
      canvas, const Offset(-17, 11), 17, const Color(0xFF53C978), opacity);
  _paintCircle(
      canvas, const Offset(17, 11), 17, const Color(0xFF32995B), opacity);
  canvas.restore();
}

void _paintNatureScene(Canvas canvas, double opacity) {
  _paintCircle(
      canvas, const Offset(150, 43), 22, const Color(0xFFFFD15C), opacity);
  _paintPath(
      canvas,
      [
        const Offset(0, 111),
        const Offset(40, 54),
        const Offset(80, 111),
      ],
      const Color(0xFF657DAB),
      opacity);
  _paintPath(
      canvas,
      [
        const Offset(49, 111),
        const Offset(108, 38),
        const Offset(167, 111),
      ],
      const Color(0xFF8293C2),
      opacity);
  _paintPath(
      canvas,
      [
        const Offset(63, 94),
        const Offset(108, 38),
        const Offset(153, 94),
        const Offset(127, 84),
        const Offset(108, 101),
        const Offset(91, 82),
      ],
      const Color(0xFFF5FAFF),
      opacity);
  final river = Path()
    ..moveTo(60, 150)
    ..cubicTo(102, 122, 119, 133, 157, 121)
    ..lineTo(200, 130)
    ..lineTo(200, 150)
    ..close();
  canvas.drawPath(river,
      Paint()..color = const Color(0xFF53B7E9).withValues(alpha: opacity));
  _paintTree(canvas, const Offset(26, 91), 0.55, opacity);
  _paintTree(canvas, const Offset(179, 91), 0.52, opacity);
  _paintFlower(canvas, const Offset(87, 125), 0.45, opacity);
  _paintFlower(canvas, const Offset(129, 128), 0.4, opacity);
}

void _paintCarrot(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintPath(
      canvas,
      [
        const Offset(-10, -15),
        const Offset(11, -15),
        const Offset(5, 24),
        const Offset(0, 38),
        const Offset(-5, 24),
      ],
      const Color(0xFFFF923F),
      opacity);
  _paintPath(
      canvas,
      [
        const Offset(0, -14),
        const Offset(-11, -31),
        const Offset(-3, -29),
        const Offset(4, -17),
      ],
      const Color(0xFF42A85A),
      opacity);
  _paintPath(
      canvas,
      [
        const Offset(2, -15),
        const Offset(14, -30),
        const Offset(7, -13),
      ],
      const Color(0xFF55BF64),
      opacity);
  canvas.restore();
}

void _paintFlower(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintLine(canvas, const Offset(0, 7), const Offset(0, 34),
      const Color(0xFF348B4B), 4, opacity);
  for (var i = 0; i < 5; i++) {
    final angle = i * math.pi * 2 / 5;
    _paintCircle(
      canvas,
      Offset(math.cos(angle) * 9, 7 + math.sin(angle) * 9),
      6,
      const Color(0xFFFF8FC0),
      opacity,
    );
  }
  _paintCircle(canvas, const Offset(0, 7), 5, const Color(0xFFFFD45B), opacity);
  canvas.restore();
}

void _paintCloud(Canvas canvas, Offset center, double opacity) {
  _paintOval(canvas, Rect.fromCenter(center: center, width: 38, height: 13),
      Colors.white, opacity * 0.76);
  _paintCircle(
      canvas, center.translate(-8, -3), 8, Colors.white, opacity * 0.76);
  _paintCircle(
      canvas, center.translate(2, -6), 10, Colors.white, opacity * 0.76);
  _paintCircle(
      canvas, center.translate(11, -2), 7, Colors.white, opacity * 0.76);
}

void _paintCircle(
  Canvas canvas,
  Offset center,
  double radius,
  Color color,
  double opacity,
) {
  canvas.drawCircle(
    center,
    radius,
    Paint()..color = color.withValues(alpha: opacity),
  );
}

void _paintOval(Canvas canvas, Rect rect, Color color, double opacity) {
  canvas.drawOval(rect, Paint()..color = color.withValues(alpha: opacity));
}

void _paintRect(Canvas canvas, Rect rect, Color color, double opacity) {
  canvas.drawRect(rect, Paint()..color = color.withValues(alpha: opacity));
}

void _paintPath(
  Canvas canvas,
  List<Offset> points,
  Color color,
  double opacity,
) {
  if (points.length < 3) return;
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final point in points.skip(1)) {
    path.lineTo(point.dx, point.dy);
  }
  path.close();
  canvas.drawPath(path, Paint()..color = color.withValues(alpha: opacity));
}

void _paintLine(
  Canvas canvas,
  Offset start,
  Offset end,
  Color color,
  double width,
  double opacity,
) {
  canvas.drawLine(
    start,
    end,
    Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round,
  );
}
