import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/puzzle/earth_image_catalog.dart';

Widget _buildEarthAssetImage(
  String assetPath,
  EarthPuzzleImageSource source, {
  double opacity = 1,
  BoxFit fit = BoxFit.cover,
}) {
  return Opacity(
    opacity: opacity,
    child: Image.asset(
      assetPath,
      fit: fit,
      filterQuality: FilterQuality.high,
      cacheWidth: 1600,
      cacheHeight: 1200,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) {
        return CustomPaint(
          painter: EarthPicturePainter(source),
        );
      },
    ),
  );
}

class EarthPicturePreview extends StatelessWidget {
  final int stage;

  const EarthPicturePreview({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    final image = EarthImageCatalog.forLevel(stage);
    if (image.assetPath != null) {
      return _buildEarthAssetImage(
        image.assetPath!,
        image,
        fit: BoxFit.contain,
      );
    }
    return CustomPaint(painter: EarthPicturePainter(image));
  }
}

class EarthPicturePainter extends CustomPainter {
  final EarthPuzzleImageSource source;

  const EarthPicturePainter(this.source);

  @override
  void paint(Canvas canvas, Size size) {
    _paintScene(canvas, Offset.zero & size, source);
  }

  @override
  bool shouldRepaint(covariant EarthPicturePainter oldDelegate) =>
      oldDelegate.source.id != source.id;
}

class EarthPictureSegmentPainter extends CustomPainter {
  final EarthPuzzleImageSource source;
  final int stage;
  final int rows;
  final int columns;
  final int pieceIndex;
  final double opacity;
  final Color outlineColor;
  final bool paintFallback;

  const EarthPictureSegmentPainter({
    required this.source,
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
        source,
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
      oldDelegate.source.id != source.id ||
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
          source: source,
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
          source: source,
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
                  child: _buildEarthAssetImage(
                    source.assetPath!,
                    source,
                    opacity: opacity,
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
  EarthPuzzleImageSource source, {
  double opacity = 1,
}) {
  if (rect.isEmpty) return;

  final scale = math.min(rect.width / 200, rect.height / 150);
  final left = rect.left + (rect.width - 200 * scale) / 2;
  final top = rect.top + (rect.height - 150 * scale) / 2;

  canvas.save();
  canvas.translate(left, top);
  canvas.scale(scale);

  if (source.levelId > 8) {
    _paintCatalogScene(canvas, source.artworkId, opacity);
    canvas.restore();
    return;
  }

  final stage = source.levelId;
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

  switch (source.artworkId) {
    case 'panda':
      _paintPanda(canvas, const Offset(100, 91), 1, opacity);
      break;
    case 'rabbit':
      _paintRabbit(canvas, const Offset(98, 70), 0.8, opacity);
      _paintCarrot(canvas, const Offset(151, 111), 0.7, opacity);
      break;
    case 'butterfly':
      _paintButterfly(canvas, const Offset(101, 82), 1.05, opacity);
      _paintFlower(canvas, const Offset(37, 119), 0.75, opacity);
      _paintFlower(canvas, const Offset(166, 119), 0.9, opacity);
      break;
    case 'lion':
      _paintLion(canvas, const Offset(101, 91), 1, opacity);
      break;
    case 'elephant':
      _paintElephant(canvas, const Offset(98, 91), 1, opacity);
      break;
    case 'parrot':
      _paintParrot(canvas, const Offset(100, 90), 1, opacity);
      break;
    case 'forest-friends':
      _paintTree(canvas, const Offset(28, 73), 0.75, opacity);
      _paintTree(canvas, const Offset(170, 72), 0.78, opacity);
      _paintPanda(canvas, const Offset(70, 99), 0.58, opacity);
      _paintFox(canvas, const Offset(134, 101), 0.65, opacity);
      break;
    case 'nature-adventure':
      _paintNatureScene(canvas, opacity);
  }

  canvas.restore();
}

void _paintCatalogScene(Canvas canvas, String artworkId, double opacity) {
  if (artworkId.startsWith('photograph-')) {
    final level = int.tryParse(
      artworkId.replaceFirst('photograph-', ''),
    );
    if (level != null) {
      _paintGeneratedEarthScene(canvas, level, opacity);
      return;
    }
  }

  final palettes = <String, List<Color>>{
    'jungle-deer': [
      const Color(0xFF8FD4B2),
      const Color(0xFF276A4A),
      const Color(0xFF154531),
    ],
    'hidden-waterfall': [
      const Color(0xFFA8E0F5),
      const Color(0xFF4F9FB5),
      const Color(0xFF286D69),
    ],
    'apple-orchard': [
      const Color(0xFFB4E2FA),
      const Color(0xFF7CBF65),
      const Color(0xFF477E3F),
    ],
    'tiger-glade': [
      const Color(0xFFFFD18B),
      const Color(0xFF83B75A),
      const Color(0xFF446A3F),
    ],
    'sunflower-field': [
      const Color(0xFF9CD7FF),
      const Color(0xFFFFE788),
      const Color(0xFF4F9A50),
    ],
    'strawberry-patch': [
      const Color(0xFFB7E9FF),
      const Color(0xFFFFC4CF),
      const Color(0xFF4C8A43),
    ],
    'toucan-canopy': [
      const Color(0xFF80D6D1),
      const Color(0xFF268D68),
      const Color(0xFF17583D),
    ],
    'orange-grove': [
      const Color(0xFFB8E5FF),
      const Color(0xFFFFD08A),
      const Color(0xFF4D8A48),
    ],
    'owl-pines': [
      const Color(0xFF748CB6),
      const Color(0xFF3E5870),
      const Color(0xFF243F3A),
    ],
    'grape-vineyard': [
      const Color(0xFFA6DDF4),
      const Color(0xFF8BC579),
      const Color(0xFF507546),
    ],
    'giraffe-savanna': [
      const Color(0xFFFFD990),
      const Color(0xFFE9B65E),
      const Color(0xFF9B793F),
    ],
    'mushroom-woodland': [
      const Color(0xFFB0DDE4),
      const Color(0xFF799C68),
      const Color(0xFF455A3F),
    ],
    'turtle-lagoon': [
      const Color(0xFF8DE0E4),
      const Color(0xFF44AEB0),
      const Color(0xFF247C78),
    ],
    'rose-garden': [
      const Color(0xFFBCE6FA),
      const Color(0xFFE8B6C7),
      const Color(0xFF54844A),
    ],
    'bluebird-meadow': [
      const Color(0xFF8BD7F5),
      const Color(0xFFB6DA7E),
      const Color(0xFF618348),
    ],
    'pumpkin-patch': [
      const Color(0xFFFFD18A),
      const Color(0xFFCF9857),
      const Color(0xFF6D763E),
    ],
    'alpine-goat': [
      const Color(0xFFB6E4FF),
      const Color(0xFF8EABC0),
      const Color(0xFF536F68),
    ],
  };
  final palette = palettes[artworkId];
  if (palette == null) {
    final generatedStage = int.tryParse(
      artworkId.replaceFirst('generated-earth-', ''),
    );
    if (generatedStage != null) {
      _paintGeneratedEarthScene(canvas, generatedStage, opacity);
      return;
    }
    throw StateError('No Earth artwork renderer is registered for $artworkId.');
  }

  final sky = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        palette[0].withValues(alpha: opacity),
        palette[1].withValues(alpha: opacity),
      ],
    ).createShader(const Rect.fromLTWH(0, 0, 200, 150));
  canvas.drawRect(const Rect.fromLTWH(0, 0, 200, 150), sky);
  _paintCircle(
    canvas,
    const Offset(166, 24),
    11,
    const Color(0xFFFFE18A),
    opacity,
  );
  canvas.drawRect(
    const Rect.fromLTWH(0, 112, 200, 38),
    Paint()..color = palette[2].withValues(alpha: opacity),
  );

  switch (artworkId) {
    case 'jungle-deer':
      _paintJungleFrame(canvas, opacity);
      _paintDeer(canvas, const Offset(101, 88), .72, opacity);
      _paintFern(canvas, const Offset(39, 124), .85, opacity);
      _paintFern(canvas, const Offset(165, 126), .7, opacity);
      break;
    case 'hidden-waterfall':
      _paintWaterfall(canvas, opacity);
      break;
    case 'apple-orchard':
      _paintAppleTree(canvas, const Offset(55, 74), .75, opacity);
      _paintAppleTree(canvas, const Offset(146, 70), .82, opacity);
      _paintApple(canvas, const Offset(99, 116), .62, opacity);
      break;
    case 'tiger-glade':
      _paintJungleFrame(canvas, opacity);
      _paintTiger(canvas, const Offset(101, 92), .76, opacity);
      break;
    case 'sunflower-field':
      for (final (center, size) in const [
        (Offset(37, 116), .62),
        (Offset(83, 106), .86),
        (Offset(136, 111), .72),
        (Offset(177, 119), .54),
      ]) {
        _paintSunflower(canvas, center, size, opacity);
      }
      break;
    case 'strawberry-patch':
      _paintLeafyPatch(canvas, opacity);
      _paintStrawberry(canvas, const Offset(54, 111), .72, opacity);
      _paintStrawberry(canvas, const Offset(100, 100), 1, opacity);
      _paintStrawberry(canvas, const Offset(149, 113), .75, opacity);
      break;
    case 'toucan-canopy':
      _paintJungleFrame(canvas, opacity);
      _paintToucan(canvas, const Offset(98, 88), .82, opacity);
      break;
    case 'orange-grove':
      _paintOrangeTree(canvas, const Offset(55, 73), .8, opacity);
      _paintOrangeTree(canvas, const Offset(147, 75), .84, opacity);
      _paintOrange(canvas, const Offset(101, 119), .62, opacity);
      break;
    case 'owl-pines':
      _paintPine(canvas, const Offset(40, 82), .92, opacity);
      _paintPine(canvas, const Offset(164, 79), 1, opacity);
      _paintOwl(canvas, const Offset(102, 82), .72, opacity);
      break;
    case 'grape-vineyard':
      _paintVine(canvas, opacity);
      _paintGrapeBunch(canvas, const Offset(74, 91), .76, opacity);
      _paintGrapeBunch(canvas, const Offset(139, 102), .9, opacity);
      break;
    case 'giraffe-savanna':
      _paintSavannaTree(canvas, const Offset(28, 84), .75, opacity);
      _paintGiraffe(canvas, const Offset(113, 91), .77, opacity);
      _paintGrass(canvas, const Offset(167, 127), .7, opacity);
      break;
    case 'mushroom-woodland':
      _paintTree(canvas, const Offset(24, 75), .72, opacity);
      _paintTree(canvas, const Offset(179, 71), .78, opacity);
      _paintMushroom(canvas, const Offset(68, 112), .72, opacity);
      _paintMushroom(canvas, const Offset(127, 108), 1, opacity);
      _paintMushroom(canvas, const Offset(165, 124), .52, opacity);
      break;
    case 'turtle-lagoon':
      _paintLagoon(canvas, opacity);
      _paintTurtle(canvas, const Offset(102, 89), .82, opacity);
      _paintReeds(canvas, const Offset(24, 119), .7, opacity);
      _paintReeds(canvas, const Offset(178, 120), .8, opacity);
      break;
    case 'rose-garden':
      _paintGardenRows(canvas, opacity);
      _paintRose(canvas, const Offset(57, 91), .82, opacity);
      _paintRose(canvas, const Offset(104, 79), 1, opacity);
      _paintRose(canvas, const Offset(150, 94), .85, opacity);
      break;
    case 'bluebird-meadow':
      _paintMeadow(canvas, opacity);
      _paintBluebird(canvas, const Offset(103, 82), .88, opacity);
      _paintFlower(canvas, const Offset(47, 126), .65, opacity);
      _paintFlower(canvas, const Offset(161, 125), .75, opacity);
      break;
    case 'pumpkin-patch':
      _paintPumpkin(canvas, const Offset(51, 112), .76, opacity);
      _paintPumpkin(canvas, const Offset(105, 99), 1, opacity);
      _paintPumpkin(canvas, const Offset(160, 113), .8, opacity);
      _paintFern(canvas, const Offset(24, 129), .56, opacity);
      break;
    case 'alpine-goat':
      _paintAlpineBackground(canvas, opacity);
      _paintAlpineGoat(canvas, const Offset(102, 87), .73, opacity);
      break;
  }
}

void _paintGeneratedEarthScene(Canvas canvas, int stage, double opacity) {
  final hue = (stage * 47) % 360;
  final sky = HSVColor.fromAHSV(1, hue.toDouble(), .34, .98).toColor();
  final horizon = HSVColor.fromAHSV(1, (hue + 115) % 360, .48, .72).toColor();
  final ground = HSVColor.fromAHSV(1, (hue + 205) % 360, .56, .48).toColor();
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 200, 150),
    Paint()
      ..shader = LinearGradient(
        colors: [
          sky.withValues(alpha: opacity),
          horizon.withValues(alpha: opacity),
        ],
      ).createShader(const Rect.fromLTWH(0, 0, 200, 150)),
  );
  final sunX = 25.0 + (stage * 37 % 150);
  _paintCircle(canvas, Offset(sunX, 26), 10 + stage % 7,
      const Color(0xFFFFE18A), opacity);
  final hill = Path()
    ..moveTo(0, 116)
    ..quadraticBezierTo(56, 76 + stage % 19, 103, 116)
    ..quadraticBezierTo(155, 83 + stage % 23, 200, 110)
    ..lineTo(200, 150)
    ..lineTo(0, 150)
    ..close();
  canvas.drawPath(hill, Paint()..color = ground.withValues(alpha: opacity));
  final landmarkX = 30.0 + (stage * 29 % 140);
  switch (stage % 3) {
    case 0:
      _paintTree(
          canvas, Offset(landmarkX, 104), .55 + (stage % 5) * .08, opacity);
      break;
    case 1:
      _paintFlower(
          canvas, Offset(landmarkX, 122), .8 + (stage % 4) * .12, opacity);
      break;
    default:
      _paintButterfly(
          canvas, Offset(landmarkX, 91), .5 + (stage % 5) * .1, opacity);
  }
}

void _paintJungleFrame(Canvas canvas, double opacity) {
  for (final (x, height) in const [(12.0, 94.0), (188.0, 102.0)]) {
    _paintRect(
      canvas,
      Rect.fromLTWH(x - 5, 12, 10, height),
      const Color(0xFF624A36),
      opacity,
    );
    for (var layer = 0; layer < 3; layer++) {
      _paintCircle(
        canvas,
        Offset(x + (layer - 1) * 12, 22 + layer * 13),
        19,
        layer.isEven ? const Color(0xFF2A8955) : const Color(0xFF43A85D),
        opacity,
      );
    }
  }
  _paintLine(canvas, const Offset(11, 24), const Offset(62, 80),
      const Color(0xFF287B4B), 5, opacity);
  _paintLine(canvas, const Offset(190, 18), const Offset(147, 75),
      const Color(0xFF287B4B), 5, opacity);
  _paintCircle(canvas, const Offset(100, 54), 45, const Color(0xFF78C874),
      opacity * .24);
}

void _paintDeer(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintOval(canvas, const Rect.fromLTWH(-39, 3, 73, 39),
      const Color(0xFF9A603A), opacity);
  _paintOval(canvas, const Rect.fromLTWH(17, -19, 20, 45),
      const Color(0xFFA96D43), opacity);
  _paintOval(canvas, const Rect.fromLTWH(26, -38, 37, 29),
      const Color(0xFFB77C4E), opacity);
  _paintOval(canvas, const Rect.fromLTWH(51, -29, 21, 12),
      const Color(0xFFE9C59C), opacity);
  _paintCircle(
      canvas, const Offset(48, -28), 2.5, const Color(0xFF172821), opacity);
  for (final x in const [-27.0, -4.0, 18.0, 34.0]) {
    _paintLine(canvas, Offset(x, 32), Offset(x - 4, 69),
        const Color(0xFF70452F), 7, opacity);
  }
  _paintLine(canvas, const Offset(38, -37), const Offset(28, -58),
      const Color(0xFF76533B), 3, opacity);
  _paintLine(canvas, const Offset(28, -58), const Offset(17, -64),
      const Color(0xFF76533B), 3, opacity);
  _paintLine(canvas, const Offset(28, -58), const Offset(39, -65),
      const Color(0xFF76533B), 3, opacity);
  _paintLine(canvas, const Offset(48, -37), const Offset(57, -57),
      const Color(0xFF76533B), 3, opacity);
  _paintLine(canvas, const Offset(57, -57), const Offset(48, -65),
      const Color(0xFF76533B), 3, opacity);
  _paintLine(canvas, const Offset(57, -57), const Offset(68, -62),
      const Color(0xFF76533B), 3, opacity);
  canvas.restore();
}

void _paintFern(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintLine(canvas, const Offset(0, 25), const Offset(0, -34),
      const Color(0xFF2F8C4B), 4, opacity);
  for (var i = 0; i < 5; i++) {
    final y = 17.0 - i * 12;
    final length = 17.0 - i * 2;
    _paintLine(canvas, Offset(0, y), Offset(-length, y - 11),
        const Color(0xFF55C26A), 4, opacity);
    _paintLine(canvas, Offset(0, y), Offset(length, y - 11),
        const Color(0xFF3BA85C), 4, opacity);
  }
  canvas.restore();
}

void _paintGrass(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  for (var blade = 0; blade < 7; blade++) {
    final x = (blade - 3) * 5.0;
    _paintLine(
        canvas,
        Offset(x, 12),
        Offset(x + (blade.isEven ? -5 : 6), -10),
        blade.isEven ? const Color(0xFF658B43) : const Color(0xFF819D4C),
        3,
        opacity);
  }
  canvas.restore();
}

void _paintWaterfall(Canvas canvas, double opacity) {
  _paintPath(
      canvas,
      [
        const Offset(0, 26),
        const Offset(53, 48),
        const Offset(47, 124),
        const Offset(0, 136),
      ],
      const Color(0xFF647D63),
      opacity);
  _paintPath(
      canvas,
      [
        const Offset(200, 21),
        const Offset(145, 44),
        const Offset(151, 124),
        const Offset(200, 137),
      ],
      const Color(0xFF4F6F5E),
      opacity);
  _paintRect(canvas, const Rect.fromLTWH(76, 35, 48, 82),
      const Color(0xFFB7EEF7), opacity);
  _paintLine(canvas, const Offset(87, 40), const Offset(84, 105),
      const Color(0xFFF4FFFF), 5, opacity);
  _paintLine(canvas, const Offset(103, 37), const Offset(108, 108),
      const Color(0xFF73D3E5), 7, opacity);
  _paintLine(canvas, const Offset(117, 41), const Offset(120, 99),
      const Color(0xFFF4FFFF), 4, opacity);
  _paintOval(canvas, const Rect.fromLTWH(47, 112, 107, 30),
      const Color(0xFF44BFE0), opacity);
  for (final x in const [18.0, 37.0, 164.0, 184.0]) {
    _paintTree(canvas, Offset(x, 78), .46, opacity);
  }
}

void _paintAppleTree(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintRect(canvas, const Rect.fromLTWH(-7, 4, 14, 74),
      const Color(0xFF795139), opacity);
  for (final offset in const [
    Offset(-21, -22),
    Offset(0, -34),
    Offset(22, -21),
    Offset(-5, 1),
  ]) {
    _paintCircle(canvas, offset, 26, const Color(0xFF3B9B50), opacity);
  }
  for (final offset in const [
    Offset(-20, -23),
    Offset(4, -12),
    Offset(23, -29),
    Offset(-2, -44),
  ]) {
    _paintApple(canvas, offset, .28, opacity);
  }
  canvas.restore();
}

void _paintApple(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintCircle(
      canvas, const Offset(-8, 0), 11, const Color(0xFFD8433E), opacity);
  _paintCircle(
      canvas, const Offset(8, 0), 11, const Color(0xFFED5B46), opacity);
  _paintPath(
      canvas,
      const [
        Offset(-18, -2),
        Offset(0, 8),
        Offset(18, -2),
        Offset(12, 16),
        Offset(0, 22),
        Offset(-12, 16),
      ],
      const Color(0xFFD8433E),
      opacity);
  _paintLine(canvas, const Offset(0, -10), const Offset(2, -19),
      const Color(0xFF69452E), 3, opacity);
  _paintOval(canvas, const Rect.fromLTWH(1, -22, 12, 6),
      const Color(0xFF54A84A), opacity);
  canvas.restore();
}

void _paintTiger(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintOval(canvas, const Rect.fromLTWH(-48, -6, 96, 48),
      const Color(0xFFE98B35), opacity);
  _paintCircle(
      canvas, const Offset(39, -11), 24, const Color(0xFFF09A3B), opacity);
  for (final x in const [-32.0, -12.0, 10.0, 30.0]) {
    _paintPath(
        canvas,
        [
          Offset(x - 7, -4),
          Offset(x, 15),
          Offset(x + 5, -4),
        ],
        const Color(0xFF352C29),
        opacity);
  }
  _paintPath(
      canvas,
      const [
        Offset(31, -27),
        Offset(33, -47),
        Offset(46, -34),
      ],
      const Color(0xFFE98B35),
      opacity);
  _paintPath(
      canvas,
      const [
        Offset(45, -31),
        Offset(62, -45),
        Offset(61, -22),
      ],
      const Color(0xFFE98B35),
      opacity);
  _paintCircle(
      canvas, const Offset(33, -13), 3, const Color(0xFF252323), opacity);
  _paintCircle(
      canvas, const Offset(47, -13), 3, const Color(0xFF252323), opacity);
  _paintOval(canvas, const Rect.fromLTWH(31, -4, 20, 12),
      const Color(0xFFFFE5B8), opacity);
  for (final x in const [-29.0, -2.0, 19.0, 37.0]) {
    _paintLine(canvas, Offset(x, 29), Offset(x + 2, 55),
        const Color(0xFFE98B35), 9, opacity);
  }
  _paintLine(canvas, const Offset(-43, 2), const Offset(-62, -5),
      const Color(0xFF352C29), 4, opacity);
  canvas.restore();
}

void _paintSunflower(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintLine(canvas, const Offset(0, 8), const Offset(0, 50),
      const Color(0xFF398A47), 5, opacity);
  _paintOval(canvas, const Rect.fromLTWH(-28, 29, 28, 12),
      const Color(0xFF4CA85A), opacity);
  _paintOval(canvas, const Rect.fromLTWH(0, 19, 28, 12),
      const Color(0xFF3E994F), opacity);
  for (var i = 0; i < 12; i++) {
    final angle = i * math.pi / 6;
    _paintOval(
      canvas,
      Rect.fromCenter(
        center: Offset(math.cos(angle) * 19, math.sin(angle) * 19),
        width: 15,
        height: 22,
      ),
      const Color(0xFFFFD23F),
      opacity,
    );
  }
  _paintCircle(canvas, Offset.zero, 14, const Color(0xFF6D482C), opacity);
  canvas.restore();
}

void _paintLeafyPatch(Canvas canvas, double opacity) {
  for (var x = 0; x < 8; x++) {
    _paintOval(
      canvas,
      Rect.fromLTWH(8 + x * 25.0, 93 + (x.isEven ? 0 : 7), 36, 24),
      x.isEven ? const Color(0xFF4FAF58) : const Color(0xFF398D4D),
      opacity,
    );
  }
}

void _paintStrawberry(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintPath(
      canvas,
      const [
        Offset(-23, -15),
        Offset(-10, -20),
        Offset(0, -16),
        Offset(10, -20),
        Offset(23, -15),
        Offset(20, 5),
        Offset(0, 34),
        Offset(-20, 5),
      ],
      const Color(0xFFE4444A),
      opacity);
  _paintPath(
      canvas,
      const [
        Offset(-17, -17),
        Offset(-4, -27),
        Offset(0, -17),
        Offset(8, -29),
        Offset(18, -16),
      ],
      const Color(0xFF48A953),
      opacity);
  for (final point in const [
    Offset(-10, -4),
    Offset(3, -6),
    Offset(13, 1),
    Offset(-6, 9),
    Offset(7, 14),
  ]) {
    _paintCircle(canvas, point, 1.8, const Color(0xFFFFE6A7), opacity);
  }
  canvas.restore();
}

void _paintToucan(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintLine(canvas, const Offset(-56, 42), const Offset(60, 42),
      const Color(0xFF744D35), 8, opacity);
  _paintOval(canvas, const Rect.fromLTWH(-28, -4, 58, 68),
      const Color(0xFF202B32), opacity);
  _paintCircle(
      canvas, const Offset(8, -31), 27, const Color(0xFF17242B), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-2, 5, 28, 38),
      const Color(0xFFF5E7C8), opacity);
  _paintPath(
      canvas,
      const [
        Offset(24, -31),
        Offset(72, -23),
        Offset(33, -8),
        Offset(18, -13),
      ],
      const Color(0xFFFFB23E),
      opacity);
  _paintPath(
      canvas,
      const [
        Offset(26, -25),
        Offset(62, -23),
        Offset(34, -18),
      ],
      const Color(0xFFE75C47),
      opacity);
  _paintCircle(
      canvas, const Offset(17, -36), 3, const Color(0xFFFFFFFF), opacity);
  _paintCircle(
      canvas, const Offset(18, -36), 1.5, const Color(0xFF111111), opacity);
  canvas.restore();
}

void _paintOrangeTree(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintRect(canvas, const Rect.fromLTWH(-6, 3, 12, 74),
      const Color(0xFF76513A), opacity);
  for (final point in const [
    Offset(-22, -17),
    Offset(0, -34),
    Offset(23, -18),
    Offset(-3, 3),
  ]) {
    _paintCircle(canvas, point, 27, const Color(0xFF3D9D4F), opacity);
  }
  for (final point in const [
    Offset(-18, -19),
    Offset(4, -33),
    Offset(23, -14),
    Offset(0, 2),
  ]) {
    _paintOrange(canvas, point, .42, opacity);
  }
  canvas.restore();
}

void _paintOrange(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintCircle(canvas, Offset.zero, 20, const Color(0xFFFF9E27), opacity);
  _paintCircle(
      canvas, const Offset(-5, -6), 4, const Color(0xFFFFC45B), opacity * .8);
  _paintLine(canvas, const Offset(0, -18), const Offset(2, -26),
      const Color(0xFF76513A), 3, opacity);
  _paintOval(canvas, const Rect.fromLTWH(2, -28, 13, 6),
      const Color(0xFF4A9F4D), opacity);
  canvas.restore();
}

void _paintPine(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintRect(canvas, const Rect.fromLTWH(-5, 16, 10, 70),
      const Color(0xFF76533B), opacity);
  for (var layer = 0; layer < 3; layer++) {
    _paintPath(
        canvas,
        [
          Offset(0, -53 + layer * 30.0),
          Offset(-27 + layer * 3.0, 21 + layer * 23.0),
          Offset(27 - layer * 3.0, 21 + layer * 23.0),
        ],
        layer.isEven ? const Color(0xFF28664E) : const Color(0xFF34785A),
        opacity);
  }
  canvas.restore();
}

void _paintOwl(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintOval(canvas, const Rect.fromLTWH(-39, -38, 78, 91),
      const Color(0xFF80533B), opacity);
  _paintPath(
      canvas,
      const [
        Offset(-32, -28),
        Offset(-39, -55),
        Offset(-12, -38),
      ],
      const Color(0xFF80533B),
      opacity);
  _paintPath(
      canvas,
      const [
        Offset(32, -28),
        Offset(39, -55),
        Offset(12, -38),
      ],
      const Color(0xFF80533B),
      opacity);
  for (final x in const [-17.0, 17.0]) {
    _paintCircle(canvas, Offset(x, -10), 16, const Color(0xFFF4E4C6), opacity);
    _paintCircle(canvas, Offset(x, -10), 7, const Color(0xFF362C26), opacity);
    _paintCircle(
        canvas, Offset(x - 2, -12), 2, const Color(0xFFFFFFFF), opacity);
  }
  _paintPath(
      canvas,
      const [
        Offset(-7, 6),
        Offset(0, 16),
        Offset(7, 6),
      ],
      const Color(0xFFFFB43F),
      opacity);
  _paintLine(canvas, const Offset(-52, 50), const Offset(52, 50),
      const Color(0xFF75523A), 6, opacity);
  canvas.restore();
}

void _paintVine(Canvas canvas, double opacity) {
  _paintLine(canvas, const Offset(12, 45), const Offset(188, 42),
      const Color(0xFF704832), 7, opacity);
  for (var x = 22; x < 190; x += 32) {
    _paintLine(canvas, Offset(x.toDouble(), 45), Offset(x + 8.0, 105),
        const Color(0xFF468B4C), 3, opacity);
    _paintOval(
      canvas,
      Rect.fromLTWH(x - 8.0, 59, 18, 8),
      const Color(0xFF5EB65A),
      opacity,
    );
  }
}

void _paintGrapeBunch(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  for (var row = 0; row < 4; row++) {
    for (var column = 0; column < 4 - row; column++) {
      _paintCircle(
        canvas,
        Offset((column - (3 - row) / 2) * 14, row * 13.0),
        8,
        row.isEven ? const Color(0xFF7543A3) : const Color(0xFF8F56B8),
        opacity,
      );
    }
  }
  _paintLine(canvas, const Offset(0, -8), const Offset(0, -25),
      const Color(0xFF638D45), 4, opacity);
  _paintOval(canvas, const Rect.fromLTWH(1, -28, 18, 8),
      const Color(0xFF6DA84B), opacity);
  canvas.restore();
}

void _paintSavannaTree(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintLine(canvas, const Offset(0, 13), const Offset(0, 69),
      const Color(0xFF75543B), 10, opacity);
  _paintLine(canvas, const Offset(0, 20), const Offset(-32, -2),
      const Color(0xFF75543B), 7, opacity);
  _paintLine(canvas, const Offset(0, 18), const Offset(35, -8),
      const Color(0xFF75543B), 7, opacity);
  _paintOval(canvas, const Rect.fromLTWH(-49, -19, 95, 34),
      const Color(0xFF527E43), opacity);
  canvas.restore();
}

void _paintGiraffe(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintOval(canvas, const Rect.fromLTWH(-31, 1, 62, 39),
      const Color(0xFFE8B550), opacity);
  _paintRect(canvas, const Rect.fromLTWH(8, -53, 18, 70),
      const Color(0xFFE8B550), opacity);
  _paintOval(canvas, const Rect.fromLTWH(4, -66, 42, 25),
      const Color(0xFFE8B550), opacity);
  for (final point in const [
    Offset(-18, 12),
    Offset(1, 7),
    Offset(17, 18),
    Offset(15, -29),
    Offset(35, -54),
  ]) {
    _paintCircle(canvas, point, 5, const Color(0xFF9B603A), opacity);
  }
  for (final x in const [-20.0, -3.0, 18.0, 28.0]) {
    _paintLine(canvas, Offset(x, 31), Offset(x + 2, 67),
        const Color(0xFFC99243), 6, opacity);
  }
  _paintLine(canvas, const Offset(17, -64), const Offset(16, -77),
      const Color(0xFF9B603A), 3, opacity);
  _paintLine(canvas, const Offset(35, -64), const Offset(38, -77),
      const Color(0xFF9B603A), 3, opacity);
  _paintCircle(
      canvas, const Offset(14, -77), 4, const Color(0xFF9B603A), opacity);
  _paintCircle(
      canvas, const Offset(39, -77), 4, const Color(0xFF9B603A), opacity);
  _paintCircle(
      canvas, const Offset(36, -54), 2.5, const Color(0xFF28231E), opacity);
  canvas.restore();
}

void _paintMushroom(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintPath(
      canvas,
      const [
        Offset(-11, -9),
        Offset(11, -9),
        Offset(8, 31),
        Offset(-8, 31),
      ],
      const Color(0xFFF2E5C8),
      opacity);
  _paintPath(
      canvas,
      const [
        Offset(-34, -8),
        Offset(-25, -31),
        Offset(0, -42),
        Offset(26, -31),
        Offset(34, -8),
      ],
      const Color(0xFFC9564B),
      opacity);
  for (final point in const [
    Offset(-15, -26),
    Offset(5, -31),
    Offset(20, -20),
  ]) {
    _paintCircle(canvas, point, 4, const Color(0xFFFFE8C8), opacity);
  }
  canvas.restore();
}

void _paintLagoon(Canvas canvas, double opacity) {
  _paintPath(
      canvas,
      const [
        Offset(0, 92),
        Offset(35, 78),
        Offset(73, 91),
        Offset(109, 77),
        Offset(154, 91),
        Offset(200, 78),
        Offset(200, 150),
        Offset(0, 150),
      ],
      const Color(0xFF41B8BD),
      opacity);
  for (var y = 102; y < 145; y += 14) {
    _paintLine(canvas, Offset(24, y.toDouble()), Offset(177, y.toDouble()),
        const Color(0xFF9AE4D9), 2, opacity * .65);
  }
  _paintCircle(
      canvas, const Offset(42, 39), 13, const Color(0xFFFFDE77), opacity);
}

void _paintTurtle(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  for (final point in const [
    Offset(-28, 19),
    Offset(29, 20),
    Offset(-21, -18),
    Offset(21, -18),
  ]) {
    _paintOval(canvas, Rect.fromCenter(center: point, width: 24, height: 17),
        const Color(0xFF69B65C), opacity);
  }
  _paintOval(canvas, const Rect.fromLTWH(-38, -29, 76, 59),
      const Color(0xFF40834C), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-27, -20, 54, 41),
      const Color(0xFFB78343), opacity);
  _paintCircle(
      canvas, const Offset(43, -3), 15, const Color(0xFF69B65C), opacity);
  _paintCircle(
      canvas, const Offset(48, -7), 2.5, const Color(0xFF142820), opacity);
  for (final x in const [-20.0, 0.0, 20.0]) {
    _paintLine(canvas, Offset(x, -16), Offset(x, 16), const Color(0xFF6B4E32),
        2, opacity);
  }
  canvas.restore();
}

void _paintReeds(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  for (var i = 0; i < 4; i++) {
    final x = i * 9.0;
    _paintLine(canvas, Offset(x, 27), Offset(x - 4, -32 + i * 4.0),
        const Color(0xFF4E994E), 4, opacity);
    _paintOval(canvas, Rect.fromLTWH(x - 8, -35 + i * 4.0, 8, 16),
        const Color(0xFF9B7043), opacity);
  }
  canvas.restore();
}

void _paintGardenRows(Canvas canvas, double opacity) {
  for (var row = 0; row < 3; row++) {
    _paintLine(canvas, Offset(0, 105 + row * 16.0),
        Offset(200, 105 + row * 16.0), const Color(0xFF63984D), 4, opacity);
  }
  for (final x in const [22.0, 178.0]) {
    _paintTree(canvas, Offset(x, 82), .44, opacity);
  }
}

void _paintRose(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintLine(canvas, const Offset(0, 7), const Offset(0, 49),
      const Color(0xFF398848), 5, opacity);
  _paintOval(canvas, const Rect.fromLTWH(-25, 22, 25, 11),
      const Color(0xFF56AC58), opacity);
  _paintOval(canvas, const Rect.fromLTWH(0, 31, 24, 10),
      const Color(0xFF438F49), opacity);
  for (var i = 0; i < 8; i++) {
    final angle = i * math.pi / 4;
    _paintCircle(
      canvas,
      Offset(math.cos(angle) * 10, math.sin(angle) * 10),
      9,
      i.isEven ? const Color(0xFFD84263) : const Color(0xFFF26F86),
      opacity,
    );
  }
  _paintCircle(canvas, Offset.zero, 7, const Color(0xFFFFB05A), opacity);
  canvas.restore();
}

void _paintMeadow(Canvas canvas, double opacity) {
  _paintPath(
      canvas,
      const [
        Offset(0, 101),
        Offset(34, 87),
        Offset(81, 102),
        Offset(132, 84),
        Offset(200, 100),
        Offset(200, 150),
        Offset(0, 150),
      ],
      const Color(0xFF6DA956),
      opacity);
  for (var i = 0; i < 10; i++) {
    final x = 13.0 + i * 20;
    _paintLine(canvas, Offset(x, 135), Offset(x - 3, 113),
        const Color(0xFF3C8E4A), 2, opacity);
  }
}

void _paintBluebird(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintLine(canvas, const Offset(-58, 42), const Offset(55, 42),
      const Color(0xFF77543A), 6, opacity);
  _paintOval(canvas, const Rect.fromLTWH(-34, -4, 66, 50),
      const Color(0xFF398FD3), opacity);
  _paintCircle(
      canvas, const Offset(27, -14), 24, const Color(0xFF56B3EA), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-13, 12, 40, 27),
      const Color(0xFFE7F3E2), opacity);
  _paintPath(
      canvas,
      const [
        Offset(46, -14),
        Offset(68, -7),
        Offset(45, -1),
      ],
      const Color(0xFFFFC74D),
      opacity);
  _paintCircle(
      canvas, const Offset(34, -20), 3, const Color(0xFFFFFFFF), opacity);
  _paintCircle(
      canvas, const Offset(35, -20), 1.5, const Color(0xFF1D2931), opacity);
  canvas.restore();
}

void _paintPumpkin(Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintOval(canvas, const Rect.fromLTWH(-30, -23, 60, 53),
      const Color(0xFFED8B2F), opacity);
  _paintOval(canvas, const Rect.fromLTWH(-16, -28, 32, 58),
      const Color(0xFFFFA33A), opacity);
  _paintLine(canvas, const Offset(0, -24), const Offset(2, -37),
      const Color(0xFF5F7135), 5, opacity);
  _paintOval(canvas, const Rect.fromLTWH(0, -39, 18, 8),
      const Color(0xFF5BA64D), opacity);
  canvas.restore();
}

void _paintAlpineBackground(Canvas canvas, double opacity) {
  _paintPath(
      canvas,
      const [
        Offset(0, 111),
        Offset(41, 47),
        Offset(77, 104),
        Offset(119, 31),
        Offset(200, 116),
      ],
      const Color(0xFF718D9B),
      opacity);
  _paintPath(
      canvas,
      const [
        Offset(93, 76),
        Offset(119, 31),
        Offset(148, 77),
        Offset(129, 68),
        Offset(118, 79),
        Offset(107, 67),
      ],
      const Color(0xFFF2F7F1),
      opacity);
  _paintCircle(
      canvas, const Offset(35, 31), 12, const Color(0xFFFFE19A), opacity);
}

void _paintAlpineGoat(
    Canvas canvas, Offset center, double scale, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  _paintOval(canvas, const Rect.fromLTWH(-42, -4, 82, 43),
      const Color(0xFFE4E2D6), opacity);
  _paintCircle(
      canvas, const Offset(39, -17), 21, const Color(0xFFE9E6DA), opacity);
  _paintLine(canvas, const Offset(46, -31), const Offset(33, -54),
      const Color(0xFF8A765B), 4, opacity);
  _paintLine(canvas, const Offset(33, -54), const Offset(38, -68),
      const Color(0xFF8A765B), 3, opacity);
  _paintLine(canvas, const Offset(55, -29), const Offset(65, -50),
      const Color(0xFF8A765B), 4, opacity);
  _paintLine(canvas, const Offset(65, -50), const Offset(61, -65),
      const Color(0xFF8A765B), 3, opacity);
  _paintCircle(
      canvas, const Offset(46, -20), 2.5, const Color(0xFF242623), opacity);
  _paintPath(
      canvas,
      const [
        Offset(36, -3),
        Offset(55, 1),
        Offset(48, 23),
        Offset(33, 22),
      ],
      const Color(0xFFB9B6AA),
      opacity);
  for (final x in const [-29.0, -5.0, 20.0, 37.0]) {
    _paintLine(canvas, Offset(x, 28), Offset(x + 2, 63),
        const Color(0xFFBDB9AD), 6, opacity);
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
