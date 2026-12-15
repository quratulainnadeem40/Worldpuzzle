import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/puzzle/jungle_path_model.dart';
import 'package:world_puzzle/puzzle/path_hint_rules.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class JunglePathWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onPathDisconnected;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const JunglePathWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onPathDisconnected,
    this.initialState,
    this.onStateChanged,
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

  final GlobalKey _boardKey = GlobalKey();
  final Map<int, List<int>> _completedPaths = {};
  final Map<int, List<int>> _unfinishedPaths = {};
  int? _activePair;
  int? _selectedPair;
  int? _pointer;
  int? _lastDragCell;
  Offset? _lastDragPosition;
  Offset? _dragPosition;
  Set<int> _hintCells = {};
  int? _hintPair;
  int? _invalidCell;
  Timer? _invalidFeedbackTimer;
  bool _completed = false;

  JunglePathLevel get _level => junglePathLevelForStage(widget.stage);

  @override
  void initState() {
    super.initState();
    _restorePaths('completedPaths', _completedPaths);
    _restorePaths('unfinishedPaths', _unfinishedPaths);
    _selectedPair = widget.initialState?['selectedPair'] is int
        ? widget.initialState!['selectedPair'] as int
        : null;
    _completed = _completedPaths.length == _level.pairs.length;
  }

  void _restorePaths(String key, Map<int, List<int>> destination) {
    final value = widget.initialState?[key];
    if (value is! Map) return;
    for (final entry in value.entries) {
      final pair = int.tryParse(entry.key.toString());
      final path = entry.value;
      if (pair != null &&
          pair >= 0 &&
          pair < _level.pairs.length &&
          path is List &&
          path.every((cell) =>
              cell is int &&
              cell >= 0 &&
              cell < _level.rows * _level.columns)) {
        destination[pair] = path.cast<int>();
      }
    }
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'completedPaths': {
        for (final entry in _completedPaths.entries)
          entry.key.toString(): entry.value,
      },
      'unfinishedPaths': {
        for (final entry in _unfinishedPaths.entries)
          entry.key.toString(): entry.value,
      },
      'selectedPair': _selectedPair,
    });
  }

  @override
  void didUpdateWidget(covariant JunglePathWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      _showNextMoveHint();
    }
  }

  void _showNextMoveHint() {
    if (_completed) return;
    final selectedPair = _activePair ?? _selectedPair;
    final pairIndex =
        selectedPair != null && !_completedPaths.containsKey(selectedPair)
            ? selectedPair
            : List.generate(_level.pairs.length, (index) => index)
                .firstWhere((index) => !_completedPaths.containsKey(index));
    final pair = _level.pairs[pairIndex];
    final activePath = _unfinishedPaths[pairIndex] ?? const <int>[];
    final route = activePath.isNotEmpty
        ? (activePath.first == pair.start
            ? pair.solution
            : pair.solution.reversed.toList())
        : pair.solution;
    final nextCell = PathHintRules.nextCell(route, activePath);
    final hint = <int>{
      activePath.isEmpty ? route.first : activePath.last,
      if (nextCell != null) nextCell,
    };
    setState(() {
      _hintCells = hint;
      _hintPair = pairIndex;
    });
  }

  int? _cellAtPosition(Offset position, double boardSize) {
    final cellSize = boardSize / _level.columns;
    final row = (position.dy / cellSize).floor();
    final column = (position.dx / cellSize).floor();
    if (row < 0 ||
        row >= _level.rows ||
        column < 0 ||
        column >= _level.columns) {
      return null;
    }
    return row * _level.columns + column;
  }

  Offset? _boardLocalPosition(Offset globalPosition) {
    final renderObject = _boardKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    return renderObject.globalToLocal(globalPosition);
  }

  void _handleDragStart(int pointer, Offset globalPosition) {
    if (_pointer != null) return;
    final localPosition = _boardLocalPosition(globalPosition);
    final renderObject = _boardKey.currentContext?.findRenderObject();
    if (localPosition == null || renderObject is! RenderBox) return;

    final boardSize = renderObject.size.width;
    _pointer = pointer;
    _lastDragPosition = localPosition;
    _lastDragCell = _cellAtPosition(localPosition, boardSize);
    if (_lastDragCell != null) {
      _beginPath(_lastDragCell!);
    }
    if (mounted) {
      setState(() => _dragPosition = localPosition);
    }
  }

  void _handleDragUpdate(Offset globalPosition) {
    if (_pointer == null) return;
    final localPosition = _boardLocalPosition(globalPosition);
    final renderObject = _boardKey.currentContext?.findRenderObject();
    if (localPosition == null || renderObject is! RenderBox) return;

    final boardSize = renderObject.size.width;
    final previousPosition = _lastDragPosition;
    if (previousPosition == null) {
      _lastDragCell = _cellAtPosition(localPosition, boardSize);
      if (_lastDragCell != null) _handleCell(_lastDragCell!);
    } else {
      final delta = localPosition - previousPosition;
      final cellSize = boardSize / _level.columns;
      final steps = math.max(
        1,
        (math.max(delta.dx.abs(), delta.dy.abs()) / (cellSize * 0.25)).ceil(),
      );
      for (var step = 1; step <= steps; step++) {
        final sample =
            Offset.lerp(previousPosition, localPosition, step / steps)!;
        final cell = _cellAtPosition(sample, boardSize);
        if (cell != _lastDragCell) {
          if (cell != null) _handleCell(cell);
          _lastDragCell = cell;
        }
      }
    }
    _lastDragPosition = localPosition;
    if (mounted) setState(() => _dragPosition = localPosition);
  }

  void _handleDragEnd(int pointer) {
    if (_pointer != pointer) return;
    _pointer = null;
    _lastDragCell = null;
    _lastDragPosition = null;
    if (mounted) {
      setState(() {
        _activePair = null;
        _dragPosition = null;
      });
    }
  }

  void _beginPath(int cell) {
    final unfinishedRoutes = _unfinishedPaths.entries
        .where((entry) => entry.value.last == cell)
        .toList();
    final unfinishedPair =
        unfinishedRoutes.isEmpty ? null : unfinishedRoutes.first.key;
    final endpointPair = _level.pairs.indexWhere(
      (pair) => pair.start == cell || pair.goal == cell,
    );
    final pairIndex = unfinishedPair ?? endpointPair;
    if (pairIndex < 0) return;

    final existingPath = _unfinishedPaths[pairIndex];
    final resumesPath = existingPath != null && existingPath.last == cell;
    final disconnected = _completedPaths.remove(pairIndex) != null;
    _invalidFeedbackTimer?.cancel();
    setState(() {
      _activePair = pairIndex;
      _selectedPair = pairIndex;
      if (!resumesPath) _unfinishedPaths[pairIndex] = [cell];
      _hintCells = {};
      _hintPair = null;
      _invalidCell = null;
      _completed = _completedPaths.length == _level.pairs.length;
    });
    if (disconnected) widget.onPathDisconnected?.call();
    FeedbackService.tap();
    _saveState();
  }

  void _handleCell(int cell) {
    final pairIndex = _activePair;
    if (pairIndex == null) return;
    final activePath = _unfinishedPaths[pairIndex];
    if (activePath == null || activePath.isEmpty) return;

    if (activePath.length > 1 && cell == activePath[activePath.length - 2]) {
      setState(() {
        activePath.removeLast();
        _hintCells = {};
        _hintPair = null;
        _invalidCell = null;
      });
      _saveState();
      return;
    }
    if (activePath.last == cell) return;
    if (!JunglePathRules.isAdjacent(
      activePath.last,
      cell,
      _level.columns,
    )) {
      _rejectMove(cell);
      return;
    }

    final pair = _level.pairs[pairIndex];
    final occupied = <int>{
      for (final entry in _completedPaths.entries)
        if (entry.key != pairIndex) ...entry.value,
      for (final entry in _unfinishedPaths.entries)
        if (entry.key != pairIndex) ...entry.value,
    };
    final otherEndpoint = _level.pairs.indexed.any(
      (entry) =>
          entry.$1 != pairIndex &&
          (entry.$2.start == cell || entry.$2.goal == cell),
    );
    if (_level.obstacles.contains(cell) ||
        occupied.contains(cell) ||
        activePath.contains(cell) ||
        otherEndpoint) {
      _rejectMove(cell);
      return;
    }

    setState(() {
      activePath.add(cell);
      _hintCells = {};
      _hintPair = null;
      _invalidCell = null;
    });
    _saveState();
    _invalidFeedbackTimer?.cancel();
    FeedbackService.tap();

    final goal = activePath.first == pair.start ? pair.goal : pair.start;
    if (cell == goal) {
      final route = List<int>.unmodifiable(activePath);
      if (!JunglePathRules.isValidRoute(
        _level,
        pair,
        route,
        occupiedCells: occupied,
      )) {
        setState(() {
          _unfinishedPaths[pairIndex]!.removeLast();
          _invalidCell = cell;
        });
        _showInvalidFeedback(cell);
        widget.onMistake?.call();
        return;
      }

      setState(() {
        _completedPaths[pairIndex] = route;
        _unfinishedPaths.remove(pairIndex);
        _activePair = null;
        _hintCells = {};
        _hintPair = null;
        _completed = _completedPaths.length == _level.pairs.length;
      });
      _saveState();
      if (_completed) widget.onSolved();
    }
  }

  void _rejectMove(int cell) {
    _showInvalidFeedback(cell);
    widget.onMistake?.call();
    FeedbackService.error();
  }

  void _showInvalidFeedback(int cell) {
    _invalidFeedbackTimer?.cancel();
    setState(() => _invalidCell = cell);
    _invalidFeedbackTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted && _invalidCell == cell) {
        setState(() => _invalidCell = null);
      }
    });
  }

  @override
  void dispose() {
    _invalidFeedbackTimer?.cancel();
    super.dispose();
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
                    onVerticalDragStart: (_) {},
                    onVerticalDragUpdate: (_) {},
                    onVerticalDragEnd: (_) {},
                    child: Listener(
                      key: _boardKey,
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (event) =>
                          _handleDragStart(event.pointer, event.position),
                      onPointerMove: (event) =>
                          _handleDragUpdate(event.position),
                      onPointerUp: (event) => _handleDragEnd(event.pointer),
                      onPointerCancel: (event) => _handleDragEnd(event.pointer),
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
                                ..._unfinishedPaths,
                                ..._completedPaths,
                              },
                              colors: _colors,
                              hintCells: _hintCells,
                              activePair: _activePair,
                              dragPosition: _dragPosition,
                              invalidCell: _invalidCell,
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'CONNECTED ${_completedPaths.length}/${level.pairs.length}  •  TOUCH A CONNECTED ENDPOINT TO REMOVE',
                          key: const ValueKey('jungle-connection-progress'),
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: compact ? 9 : 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (_invalidCell != null)
                          Text(
                            'MATCH THE SAME COLOR DOTS',
                            key: const ValueKey('jungle-invalid-feedback'),
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xFFFF7B83),
                              fontSize: compact ? 8 : 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        if (_hintPair != null)
                          Text(
                            'HINT: ${level.pairs[_hintPair!].name.toUpperCase()} PATH',
                            key: const ValueKey('jungle-hint-status'),
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xFFFFE08A),
                              fontSize: compact ? 8 : 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                      ],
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
  final int? activePair;
  final Offset? dragPosition;
  final int? invalidCell;

  const _JungleBoardPainter({
    required this.level,
    required this.paths,
    required this.colors,
    required this.hintCells,
    required this.activePair,
    required this.dragPosition,
    required this.invalidCell,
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
      if (invalidCell == cell) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect.deflate(cellSize * 0.08),
            Radius.circular(cellSize * 0.12),
          ),
          Paint()..color = const Color(0x99FF4F5B),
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
        _drawVine(canvas, linePath, color, cellSize);
      }
    }

    final activePath = activePair == null ? null : paths[activePair];
    if (dragPosition != null && activePath != null && activePath.isNotEmpty) {
      final previewPath = Path()
        ..moveTo(_centerAt(activePath.first, cellSize).dx,
            _centerAt(activePath.first, cellSize).dy);
      for (final cell in activePath.skip(1)) {
        final center = _centerAt(cell, cellSize);
        previewPath.lineTo(center.dx, center.dy);
      }
      previewPath.lineTo(dragPosition!.dx, dragPosition!.dy);
      _drawVine(
        canvas,
        previewPath,
        colors[level.pairs[activePair!].color],
        cellSize,
      );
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

  void _drawVine(Canvas canvas, Path path, Color color, double cellSize) {
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.34)
        ..strokeWidth = cellSize * 0.48
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = cellSize * 0.34
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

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
      oldDelegate.hintCells != hintCells ||
      oldDelegate.activePair != activePair ||
      oldDelegate.dragPosition != dragPosition ||
      oldDelegate.invalidCell != invalidCell;
}
