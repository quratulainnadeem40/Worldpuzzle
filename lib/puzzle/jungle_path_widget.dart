import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/puzzle/jungle_path_model.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class JunglePathWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const JunglePathWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<JunglePathWidget> createState() => _JunglePathWidgetState();
}

class _JunglePathWidgetState extends State<JunglePathWidget> {
  static const _colors = [
    Color(0xFF72E39B),
    Color(0xFF48D8E8),
    Color(0xFFFF78C7),
    Color(0xFFFFC857),
    Color(0xFFB7EB62),
    Color(0xFFB59BFF),
    Color(0xFFFF9167),
  ];

  final Map<int, List<int>> _completedPaths = {};
  List<int> _activePath = [];
  int? _activePair;
  int? _pointer;
  Set<int> _hintCells = {};
  bool _completed = false;

  JunglePathLevel get _level => junglePathLevels[
      (widget.stage - 1).clamp(0, junglePathLevels.length - 1).toInt()];

  @override
  void didUpdateWidget(covariant JunglePathWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      _showNextMoveHint();
    }
  }

  void _showNextMoveHint() {
    if (_completed) return;
    final pairIndex = _activePair ??
        List.generate(_level.pairs.length, (index) => index).firstWhere(
          (index) => !_completedPaths.containsKey(index),
        );
    final pair = _level.pairs[pairIndex];
    final route = _activePath.isNotEmpty
        ? (_activePath.first == pair.start
            ? pair.solution
            : pair.solution.reversed.toList())
        : pair.solution;
    var nextIndex = 1;
    while (nextIndex < _activePath.length &&
        nextIndex < route.length &&
        _activePath[nextIndex] == route[nextIndex]) {
      nextIndex++;
    }
    final hint = <int>{
      if (_activePath.isEmpty) route.first,
      route[math.min(nextIndex, route.length - 1)],
    };
    setState(() => _hintCells = hint);
  }

  void _handleLocalPosition(Offset position, double boardSize) {
    final cellSize = boardSize / _level.columns;
    final row = (position.dy / cellSize).floor();
    final column = (position.dx / cellSize).floor();
    if (row < 0 ||
        row >= _level.rows ||
        column < 0 ||
        column >= _level.columns) {
      return;
    }
    _handleCell(row * _level.columns + column);
  }

  void _handleCell(int cell) {
    if (_completed) return;
    if (_activePair == null) {
      final pairIndex = _level.pairs.indexWhere(
        (pair) => pair.start == cell || pair.goal == cell,
      );
      if (pairIndex < 0) return;
      _completedPaths.remove(pairIndex);
      setState(() {
        _activePair = pairIndex;
        _activePath = [cell];
        _hintCells = {};
      });
      FeedbackService.tap();
      return;
    }

    if (_activePath.length > 1 && cell == _activePath[_activePath.length - 2]) {
      setState(() {
        _activePath.removeLast();
        _hintCells = {};
      });
      return;
    }
    if (_activePath.last == cell) return;
    if (!JunglePathRules.isAdjacent(
      _activePath.last,
      cell,
      _level.columns,
    )) {
      _rejectMove();
      return;
    }

    final pairIndex = _activePair!;
    final pair = _level.pairs[pairIndex];
    final occupied = <int>{
      for (final entry in _completedPaths.entries)
        if (entry.key != pairIndex) ...entry.value,
    };
    final otherEndpoint = _level.pairs.any(
      (other) => other != pair && (other.start == cell || other.goal == cell),
    );
    if (_level.obstacles.contains(cell) ||
        occupied.contains(cell) ||
        _activePath.contains(cell) ||
        otherEndpoint) {
      _rejectMove();
      return;
    }

    setState(() {
      _activePath.add(cell);
      _hintCells = {};
    });
    FeedbackService.tap();

    final goal = _activePath.first == pair.start ? pair.goal : pair.start;
    if (cell == goal) {
      final route = List<int>.unmodifiable(_activePath);
      setState(() {
        _completedPaths[pairIndex] = route;
        _activePair = null;
        _activePath = [];
        _hintCells = {};
        _completed = _completedPaths.length == _level.pairs.length;
      });
      if (_completed) widget.onSolved();
    }
  }

  void _rejectMove() {
    FeedbackService.error();
  }

  @override
  Widget build(BuildContext context) {
    final level = _level;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 350;
        final horizontalPadding = compact ? 4.0 : 12.0;
        final boardSize = math
            .min(
              constraints.maxWidth - horizontalPadding * 2 - 14,
              390.0,
            )
            .clamp(220.0, 390.0)
            .toDouble();

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 11 : 15,
                  vertical: compact ? 8 : 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xDD153C2B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF8FCE67).withValues(alpha: 0.75),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.forest_rounded,
                      color: Color(0xFFB7EB62),
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            level.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 14 : 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            '${level.difficulty}  •  ${level.pairs.length} COLOR PAIRS',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: const Color(0xFFCAE8B1),
                              fontSize: compact ? 8 : 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.water_drop_rounded,
                      color: Color(0xFF56D5E4),
                      size: 19,
                    ),
                  ],
                ),
              ),
              SizedBox(height: compact ? 7 : 10),
              Text(
                level.instruction,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFFE0F2D5),
                  fontSize: compact ? 10 : 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: compact ? 8 : 12),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF63864A), Color(0xFF3C5939)],
                    ),
                    border: Border.all(
                      color: const Color(0xFFC9A66B),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x77000000),
                        blurRadius: 16,
                        offset: Offset(0, 7),
                      ),
                    ],
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) {},
                    onPanUpdate: (_) {},
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (event) {
                        _pointer = event.pointer;
                        _handleLocalPosition(event.localPosition, boardSize);
                      },
                      onPointerMove: (event) {
                        if (_pointer == event.pointer) {
                          _handleLocalPosition(event.localPosition, boardSize);
                        }
                      },
                      onPointerUp: (event) {
                        if (_pointer == event.pointer) _pointer = null;
                      },
                      onPointerCancel: (event) {
                        if (_pointer == event.pointer) _pointer = null;
                      },
                      child: Semantics(
                        label:
                            'Jungle path puzzle, level ${level.number}. ${level.instruction}',
                        child: SizedBox(
                          width: boardSize,
                          height: boardSize,
                          child: CustomPaint(
                            key: const ValueKey('jungle-board'),
                            painter: _JungleBoardPainter(
                              level: level,
                              paths: {
                                ..._completedPaths,
                                if (_activePair != null)
                                  _activePair!: List<int>.unmodifiable(
                                    _activePath,
                                  ),
                              },
                              colors: _colors,
                              hintCells: _hintCells,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: compact ? 6 : 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.touch_app_rounded,
                    size: 15,
                    color: Color(0xFFB7EB62),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Touch an endpoint, then drag to its twin',
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: compact ? 9 : 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _JungleBoardPainter extends CustomPainter {
  final JunglePathLevel level;
  final Map<int, List<int>> paths;
  final List<Color> colors;
  final Set<int> hintCells;

  const _JungleBoardPainter({
    required this.level,
    required this.paths,
    required this.colors,
    required this.hintCells,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellSize = size.width / level.columns;
    final board = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(13)),
      Paint()..color = const Color(0xFF173B2B),
    );

    for (var cell = 0; cell < level.cellCount; cell++) {
      final row = cell ~/ level.columns;
      final column = cell % level.columns;
      final rect = Rect.fromLTWH(
        column * cellSize,
        row * cellSize,
        cellSize,
        cellSize,
      );

      if ((row + column).isEven) {
        canvas.drawRect(
          rect,
          Paint()..color = const Color(0x0FFFFFFF),
        );
      }
      if (hintCells.contains(cell)) {
        canvas.drawRect(
          rect.deflate(cellSize * 0.09),
          Paint()..color = const Color(0x668BF36B),
        );
      }
      if (level.obstacles.contains(cell)) {
        _drawRock(canvas, rect, cellSize);
      }
    }

    final gridPaint = Paint()
      ..color = const Color(0xFFB7D18A).withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (var index = 1; index < level.columns; index++) {
      final offset = index * cellSize;
      canvas.drawLine(
          Offset(offset, 0), Offset(offset, size.height), gridPaint);
      canvas.drawLine(Offset(0, offset), Offset(size.width, offset), gridPaint);
    }

    for (final entry in paths.entries) {
      if (entry.value.isEmpty) continue;
      final color = colors[level.pairs[entry.key].color];
      final centers =
          entry.value.map((cell) => _centerAt(cell, cellSize)).toList();
      if (centers.length > 1) {
        final linePath = Path()..moveTo(centers.first.dx, centers.first.dy);
        for (final center in centers.skip(1)) {
          linePath.lineTo(center.dx, center.dy);
        }
        canvas.drawPath(
          linePath,
          Paint()
            ..color = color.withValues(alpha: 0.34)
            ..strokeWidth = cellSize * 0.48
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.drawPath(
          linePath,
          Paint()
            ..color = color
            ..strokeWidth = cellSize * 0.34
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke,
        );
      }
    }

    for (final pair in level.pairs) {
      _drawEndpoint(
        canvas,
        _centerAt(pair.start, cellSize),
        cellSize,
        colors[pair.color],
      );
      _drawEndpoint(
        canvas,
        _centerAt(pair.goal, cellSize),
        cellSize,
        colors[pair.color],
      );
    }

    for (final cell in hintCells) {
      final center = _centerAt(cell, cellSize);
      canvas.drawCircle(
        center,
        cellSize * 0.43,
        Paint()
          ..color = const Color(0xFFFFE08A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  Offset _centerAt(int cell, double cellSize) => Offset(
        (cell % level.columns + 0.5) * cellSize,
        (cell ~/ level.columns + 0.5) * cellSize,
      );

  void _drawRock(Canvas canvas, Rect cell, double cellSize) {
    final center = cell.center;
    final rockRect = Rect.fromCenter(
      center: center,
      width: cellSize * 0.64,
      height: cellSize * 0.56,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rockRect, Radius.circular(cellSize * 0.2)),
      Paint()..color = const Color(0xFF85745A),
    );
    canvas.drawOval(
      Rect.fromLTWH(
        rockRect.left + cellSize * 0.08,
        rockRect.top + cellSize * 0.08,
        cellSize * 0.29,
        cellSize * 0.12,
      ),
      Paint()..color = const Color(0xFFB9A17A),
    );
  }

  void _drawEndpoint(
      Canvas canvas, Offset center, double cellSize, Color color) {
    final radius = math.min(cellSize * 0.31, 18.0);
    canvas.drawCircle(
      center,
      radius + 2,
      Paint()..color = const Color(0xFFDCEACB),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(center, radius * 0.78, Paint()..color = color);
    canvas.drawCircle(
      center,
      radius * 0.25,
      Paint()..color = const Color(0xFFF9FFF4),
    );
  }

  @override
  bool shouldRepaint(covariant _JungleBoardPainter oldDelegate) =>
      oldDelegate.level != level ||
      oldDelegate.paths != paths ||
      oldDelegate.hintCells != hintCells;
}
