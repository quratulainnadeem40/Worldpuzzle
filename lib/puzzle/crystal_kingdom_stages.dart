import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/puzzle/path_hint_rules.dart';
import 'package:world_puzzle/puzzle/puzzle_placement.dart';
import 'package:world_puzzle/puzzle/puzzle_snapshot.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class CrystalKingdomStage extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onHintProgress;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const CrystalKingdomStage({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onHintProgress,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<CrystalKingdomStage> createState() => _CrystalKingdomStageState();
}

class _CrystalKingdomStageState extends State<CrystalKingdomStage> {
  static const _levelInfo = [
    ('Crystal Jigsaw', 'VERY EASY', 'Restore the Crystal Castle picture.'),
    ('Crystal Maze', 'EASY', 'Collect the loose gems and find the exit.'),
    ('Crystal Sliding Puzzle', 'EASY', 'Arrange the numbered crystal tiles.'),
    ('Crystal Memory', 'MEDIUM', 'Find every matching pair of crystals.'),
    ('Crystal Match', 'MEDIUM', 'Match crystals in rows to charge the core.'),
    (
      'Energy Connection',
      'MEDIUM-HARD',
      'Connect every source to its receiver.'
    ),
    ('Crystal Logic', 'HARD', 'Solve three patterns to unlock the chamber.'),
  ];

  Map<String, dynamic>? _stageSnapshot(int stage) {
    if (widget.initialState?['subStage'] != stage) return null;
    final value = widget.initialState?['state'];
    return value is Map<String, dynamic> ? value : null;
  }

  void _saveStage(int stage, Map<String, dynamic> state) {
    widget.onStateChanged?.call({'subStage': stage, 'state': state});
  }

  @override
  void didUpdateWidget(covariant CrystalKingdomStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onHintProgress?.call();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final stage = (widget.stage - 1).clamp(0, _levelInfo.length - 1);
    final info = _levelInfo[stage];

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : MediaQuery.sizeOf(context).height * .68;

        return SizedBox(
          height: height,
          child: Column(
            children: [
              _CrystalMissionHeader(
                title: info.$1,
                difficulty: info.$2,
                instruction: info.$3,
                stage: widget.stage,
              ),
              const SizedBox(height: 8),
              Expanded(child: _buildPuzzle(stage + 1)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPuzzle(int stage) {
    switch (stage) {
      case 1:
        return _CrystalCastleJigsaw(
          hintTrigger: widget.hintTrigger,
          onSolved: widget.onSolved,
          onMistake: widget.onMistake,
          onHintProgress: widget.onHintProgress,
          initialState: _stageSnapshot(1),
          onStateChanged: (state) => _saveStage(1, state),
        );
      case 2:
        return _CrystalMaze(
          hintTrigger: widget.hintTrigger,
          onSolved: widget.onSolved,
          onMistake: widget.onMistake,
          onHintProgress: widget.onHintProgress,
          initialState: _stageSnapshot(2),
          onStateChanged: (state) => _saveStage(2, state),
        );
      case 3:
        return _CrystalSlidingPuzzle(
          hintTrigger: widget.hintTrigger,
          onSolved: widget.onSolved,
          onMistake: widget.onMistake,
          onHintProgress: widget.onHintProgress,
          initialState: _stageSnapshot(3),
          onStateChanged: (state) => _saveStage(3, state),
        );
      case 4:
        return _CrystalMemoryPuzzle(
          hintTrigger: widget.hintTrigger,
          onSolved: widget.onSolved,
          onMistake: widget.onMistake,
          onHintProgress: widget.onHintProgress,
          initialState: _stageSnapshot(4),
          onStateChanged: (state) => _saveStage(4, state),
        );
      case 5:
        return _CrystalMatchThreePuzzle(
          hintTrigger: widget.hintTrigger,
          onSolved: widget.onSolved,
          onMistake: widget.onMistake,
          onHintProgress: widget.onHintProgress,
          initialState: _stageSnapshot(5),
          onStateChanged: (state) => _saveStage(5, state),
        );
      case 6:
        return _CrystalEnergyConnection(
          hintTrigger: widget.hintTrigger,
          onSolved: widget.onSolved,
          onMistake: widget.onMistake,
          onHintProgress: widget.onHintProgress,
          initialState: _stageSnapshot(6),
          onStateChanged: (state) => _saveStage(6, state),
        );
      default:
        return _CrystalLogicPuzzle(
          hintTrigger: widget.hintTrigger,
          onSolved: widget.onSolved,
          onMistake: widget.onMistake,
          onHintProgress: widget.onHintProgress,
          initialState: _stageSnapshot(7),
          onStateChanged: (state) => _saveStage(7, state),
        );
    }
  }
}

class _CrystalMissionHeader extends StatelessWidget {
  final String title;
  final String difficulty;
  final String instruction;
  final int stage;

  const _CrystalMissionHeader({
    required this.title,
    required this.difficulty,
    required this.instruction,
    required this.stage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF202456), Color(0xFF121532)],
        ),
        borderRadius: BorderRadius.circular(15),
        border:
            Border.all(color: const Color(0xFFB88CFF).withValues(alpha: .6)),
      ),
      child: Row(
        children: [
          const Icon(Icons.diamond_rounded, color: Color(0xFF61E9FF), size: 25),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LEVEL $stage • $title',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .45,
                  ),
                ),
                Text(
                  instruction,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFD8D4FF),
                    fontSize: 9,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Text(
            difficulty,
            style: const TextStyle(
              color: Color(0xFFFFD66B),
              fontSize: 8,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _CrystalCastleJigsaw extends StatefulWidget {
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onHintProgress;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const _CrystalCastleJigsaw({
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onHintProgress,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<_CrystalCastleJigsaw> createState() => _CrystalCastleJigsawState();
}

class _CrystalCastleJigsawState extends State<_CrystalCastleJigsaw> {
  static const _rows = 3;
  static const _columns = 3;
  static const _trayOrder = [8, 2, 6, 1, 7, 3, 5, 0, 4];

  late PuzzlePlacementState _placement;
  int? _hintedSlot;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _reset();
    final slots = snapshotSlots(widget.initialState, 'slots', _rows * _columns);
    if (slots != null) {
      _placement = PuzzlePlacementState.fromSlots(
        pieceCount: _rows * _columns,
        slotsByPiece: slots,
      );
      _completed = _placement.isComplete;
    }
  }

  @override
  void didUpdateWidget(covariant _CrystalCastleJigsaw oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      _showHint();
    }
  }

  void _reset() {
    _placement = PuzzlePlacementState(pieceCount: _rows * _columns);
    _hintedSlot = null;
    _completed = false;
  }

  void _showHint() {
    if (_completed) return;
    final next =
        List<int>.generate(_rows * _columns, (index) => index).firstWhere(
      (piece) => !_placement.isPieceCorrect(piece),
      orElse: () => -1,
    );
    if (next >= 0) {
      setState(() => _hintedSlot = next);
      _saveState();
    }
  }

  void _drop(int slot, PuzzlePieceDrag drag) {
    if (_completed || !_placement.movePiece(drag.pieceId, slot)) return;
    widget.onHintProgress?.call();
    setState(() {
      _hintedSlot = null;
      _completed = _placement.isComplete;
    });
    _saveState();
    if (_placement.isCorrectAtSlot(slot)) {
      unawaited(FeedbackService.tap());
    } else {
      widget.onMistake?.call();
      unawaited(FeedbackService.error());
    }
    if (_completed) widget.onSolved();
  }

  void _returnToTray(PuzzlePieceDrag drag) {
    if (_completed || !_placement.returnPieceToTray(drag.pieceId)) return;
    widget.onHintProgress?.call();
    setState(() => _hintedSlot = null);
    _saveState();
    unawaited(FeedbackService.tap());
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'slots': _placement.slotsByPiece,
      'completed': _placement.isComplete,
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boardHeight =
            math.min(constraints.maxHeight * .62, constraints.maxWidth * .72);
        final boardWidth = boardHeight * 4 / 3;

        return Column(
          children: [
            Expanded(
              child: Center(
                child: SizedBox(
                  width: boardWidth,
                  height: boardHeight,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF090D27),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: const Color(0xFF63E8FF),
                        width: 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(color: Color(0x66544CFF), blurRadius: 16),
                      ],
                    ),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: _columns,
                        crossAxisSpacing: 2,
                        mainAxisSpacing: 2,
                        childAspectRatio: 4 / 3,
                      ),
                      itemCount: _rows * _columns,
                      itemBuilder: (context, slot) =>
                          DragTarget<PuzzlePieceDrag>(
                        key: ValueKey('crystal-jigsaw-slot-$slot'),
                        onWillAcceptWithDetails: (details) =>
                            !_completed && details.data.sourceSlot != slot,
                        onAcceptWithDetails: (details) =>
                            _drop(slot, details.data),
                        builder: (context, candidates, rejected) {
                          final piece = _placement.pieceAtSlot(slot);
                          final isPlaced = piece != null;
                          final isCorrect = _placement.isCorrectAtSlot(slot);
                          final isHint = _hintedSlot == slot;
                          final isWrong = isPlaced && !isCorrect;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: isWrong
                                  ? const Color(0xFF9A2E54)
                                  : candidates.isNotEmpty
                                      ? const Color(0xFF443C7D)
                                      : const Color(0xFF1A1D48),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isWrong
                                    ? const Color(0xFFFF7082)
                                    : isHint
                                        ? const Color(0xFFFFD66B)
                                        : const Color(0xFF94D8FF)
                                            .withValues(alpha: .62),
                                width: isHint || isWrong ? 2 : 1,
                              ),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (piece == null)
                                  CustomPaint(
                                    painter: _CrystalCastleTilePainter(
                                      row: slot ~/ _columns,
                                      column: slot % _columns,
                                      opacity: .25,
                                    ),
                                  )
                                else
                                  Draggable<PuzzlePieceDrag>(
                                    key: ValueKey(
                                        'crystal-jigsaw-board-piece-$piece'),
                                    data: PuzzlePieceDrag(
                                      pieceId: piece,
                                      sourceSlot: slot,
                                    ),
                                    maxSimultaneousDrags: 1,
                                    feedback: Material(
                                      color: Colors.transparent,
                                      child: _castlePiece(
                                        piece,
                                        62,
                                        highlighted: true,
                                      ),
                                    ),
                                    childWhenDragging: Opacity(
                                      opacity: .2,
                                      child: CustomPaint(
                                        painter: _CrystalCastleTilePainter(
                                          row: piece ~/ _columns,
                                          column: piece % _columns,
                                        ),
                                      ),
                                    ),
                                    child: CustomPaint(
                                      painter: _CrystalCastleTilePainter(
                                        row: piece ~/ _columns,
                                        column: piece % _columns,
                                      ),
                                    ),
                                  ),
                                if (isCorrect)
                                  const Align(
                                    alignment: Alignment.bottomRight,
                                    child: Icon(
                                      Icons.check_circle_rounded,
                                      color: Color(0xFF9CF0AE),
                                      size: 15,
                                    ),
                                  ),
                                if (isWrong)
                                  const Align(
                                    alignment: Alignment.bottomRight,
                                    child: Icon(
                                      Icons.error_rounded,
                                      color: Color(0xFFFF7082),
                                      size: 15,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const Text(
              'DRAG EACH CASTLE FRAGMENT INTO ITS MATCHING SLOT',
              style: TextStyle(
                color: Color(0xFFB9C9FF),
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: .45,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 66,
              child: DragTarget<PuzzlePieceDrag>(
                onWillAcceptWithDetails: (details) =>
                    !_completed && details.data.sourceSlot != null,
                onAcceptWithDetails: (details) => _returnToTray(details.data),
                builder: (context, candidates, rejected) => ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final piece in _trayOrder)
                      if (!_placement.isPiecePlaced(piece))
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Draggable<PuzzlePieceDrag>(
                            data: PuzzlePieceDrag(
                              pieceId: piece,
                              sourceSlot: null,
                            ),
                            feedback: Material(
                              color: Colors.transparent,
                              child: _castlePiece(piece, 62, highlighted: true),
                            ),
                            childWhenDragging: Opacity(
                              opacity: .2,
                              child: _castlePiece(piece, 62),
                            ),
                            child: _castlePiece(
                              piece,
                              62,
                              highlighted: _hintedSlot == piece,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _castlePiece(int piece, double size, {bool highlighted = false}) {
    return Container(
      key: ValueKey('crystal-jigsaw-piece-$piece'),
      width: size,
      height: size * .72,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color:
              highlighted ? const Color(0xFFFFD66B) : const Color(0xFF9B8CFF),
          width: highlighted ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _CrystalCastleTilePainter(
          row: piece ~/ _columns,
          column: piece % _columns,
        ),
      ),
    );
  }
}

class _CrystalCastleTilePainter extends CustomPainter {
  final int row;
  final int column;
  final double opacity;

  const _CrystalCastleTilePainter({
    required this.row,
    required this.column,
    this.opacity = 1,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullSize = Size(size.width * 3, size.height * 3);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(-column * size.width, -row * size.height);
    _paintCastle(canvas, fullSize, opacity);
    canvas.restore();
  }

  void _paintCastle(Canvas canvas, Size size, double alpha) {
    final bounds = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF151C54), Color(0xFF532A82), Color(0xFF171D50)],
      ).createShader(bounds);
    canvas.drawRect(bounds, background);

    for (var i = 0; i < 16; i++) {
      final x = (i * 37 % 97) / 97 * size.width;
      final y = (i * 23 % 89) / 89 * size.height;
      canvas.drawCircle(
        Offset(x, y),
        size.width * (i % 3 == 0 ? .008 : .005),
        Paint()..color = const Color(0xFFBDEFFF).withValues(alpha: .7 * alpha),
      );
    }

    final basePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF8C6EFF), Color(0xFF3946AA), Color(0xFFB267D7)],
      ).createShader(bounds)
      ..color = Colors.white.withValues(alpha: alpha);
    final castle = Path()
      ..moveTo(size.width * .19, size.height * .81)
      ..lineTo(size.width * .19, size.height * .48)
      ..lineTo(size.width * .31, size.height * .48)
      ..lineTo(size.width * .31, size.height * .38)
      ..lineTo(size.width * .40, size.height * .38)
      ..lineTo(size.width * .40, size.height * .29)
      ..lineTo(size.width * .60, size.height * .29)
      ..lineTo(size.width * .60, size.height * .38)
      ..lineTo(size.width * .69, size.height * .38)
      ..lineTo(size.width * .69, size.height * .48)
      ..lineTo(size.width * .81, size.height * .48)
      ..lineTo(size.width * .81, size.height * .81)
      ..close();
    canvas.drawPath(castle, basePaint);

    final spirePaint = Paint()
      ..color = const Color(0xFF55E9FF).withValues(alpha: alpha);
    for (final x in [.25, .35, .50, .65, .75]) {
      final path = Path()
        ..moveTo(size.width * (x - .06), size.height * .48)
        ..lineTo(size.width * x, size.height * (x == .50 ? .12 : .30))
        ..lineTo(size.width * (x + .06), size.height * .48)
        ..close();
      canvas.drawPath(path, spirePaint);
    }

    final windowPaint = Paint()
      ..color = const Color(0xFFFFD66B).withValues(alpha: .9 * alpha);
    for (final x in [.29, .45, .55, .71]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(size.width * x, size.height * .59),
            width: size.width * .035,
            height: size.height * .09,
          ),
          Radius.circular(size.width * .02),
        ),
        windowPaint,
      );
    }

    final core = Path()
      ..moveTo(size.width * .50, size.height * .44)
      ..lineTo(size.width * .55, size.height * .54)
      ..lineTo(size.width * .50, size.height * .64)
      ..lineTo(size.width * .45, size.height * .54)
      ..close();
    canvas.drawPath(
      core,
      Paint()
        ..color = const Color(0xFFFF83E1).withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      core,
      Paint()..color = const Color(0xFFFFA9EE).withValues(alpha: alpha),
    );

    final waterfallPaint = Paint()
      ..color = const Color(0xFF50E8FF).withValues(alpha: .8 * alpha)
      ..strokeWidth = size.width * .018
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * .39, size.height * .62),
      Offset(size.width * .34, size.height * .94),
      waterfallPaint,
    );
    canvas.drawLine(
      Offset(size.width * .61, size.height * .62),
      Offset(size.width * .66, size.height * .94),
      waterfallPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CrystalCastleTilePainter oldDelegate) =>
      oldDelegate.row != row ||
      oldDelegate.column != column ||
      oldDelegate.opacity != opacity;
}

class _CrystalMaze extends StatefulWidget {
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onHintProgress;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const _CrystalMaze({
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onHintProgress,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<_CrystalMaze> createState() => _CrystalMazeState();
}

class _CrystalMazeState extends State<_CrystalMaze> {
  static const _maze = [
    [0, 0, 1, 0, 0, 0, 0],
    [1, 0, 1, 0, 1, 1, 0],
    [0, 0, 0, 0, 1, 0, 0],
    [0, 1, 1, 0, 1, 0, 1],
    [0, 0, 0, 0, 0, 0, 0],
    [1, 1, 0, 1, 1, 1, 0],
    [0, 0, 0, 0, 0, 0, 0],
  ];
  static const _goal = 48;
  static const _shards = {17, 31, 41};

  int _player = 0;
  int _moves = 0;
  int? _hintCell;
  final Set<int> _collected = {};
  bool _completed = false;
  Offset? _swipeStart;

  @override
  void initState() {
    super.initState();
    final player = snapshotInt(widget.initialState, 'player');
    final collected = snapshotInts(widget.initialState, 'collected');
    if (player != null &&
        player >= 0 &&
        player < _maze.length * _maze.length &&
        _maze[player ~/ 7][player % 7] == 0) {
      _player = player;
      if (collected != null &&
          collected.every((cell) => _shards.contains(cell))) {
        _collected.addAll(collected);
      }
      _moves = snapshotInt(widget.initialState, 'moves') ?? 0;
      _completed = snapshotBool(widget.initialState, 'completed') ?? false;
    }
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'player': _player,
      'moves': _moves,
      'collected': _collected.toList(),
      'completed': _completed,
    });
  }

  @override
  void didUpdateWidget(covariant _CrystalMaze oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) _showHint();
  }

  void _showHint() {
    final nextShards = _shards.where((shard) => !_collected.contains(shard));
    final destination = nextShards.isEmpty ? _goal : nextShards.first;
    final path = _shortestPath(_player, destination);
    if (path.length > 1) setState(() => _hintCell = path[1]);
  }

  List<int> _shortestPath(int start, int destination) {
    final queue = <int>[start];
    final previous = <int, int?>{start: null};
    for (var i = 0; i < queue.length; i++) {
      final cell = queue[i];
      if (cell == destination) break;
      final row = cell ~/ 7;
      final col = cell % 7;
      for (final next in [
        if (row > 0) cell - 7,
        if (row < 6) cell + 7,
        if (col > 0) cell - 1,
        if (col < 6) cell + 1,
      ]) {
        if (_maze[next ~/ 7][next % 7] == 0 && !previous.containsKey(next)) {
          previous[next] = cell;
          queue.add(next);
        }
      }
    }
    if (!previous.containsKey(destination)) return const [];
    final path = <int>[];
    int? cell = destination;
    while (cell != null) {
      path.add(cell);
      cell = previous[cell];
    }
    return path.reversed.toList();
  }

  void _move(int rowDelta, int colDelta) {
    if (_completed) return;
    final row = _player ~/ 7 + rowDelta;
    final col = _player % 7 + colDelta;
    if (row < 0 || row >= 7 || col < 0 || col >= 7 || _maze[row][col] == 1) {
      widget.onMistake?.call();
      unawaited(FeedbackService.error());
      return;
    }
    final next = row * 7 + col;
    widget.onHintProgress?.call();
    unawaited(FeedbackService.tap());
    setState(() {
      _player = next;
      _moves++;
      _hintCell = null;
      if (_shards.contains(next)) _collected.add(next);
      _completed = next == _goal && _collected.length == _shards.length;
    });
    _saveState();
    if (_completed) widget.onSolved();
  }

  void _handleSwipe(DragEndDetails details) {
    final start = _swipeStart;
    if (start == null) return;
    final delta = details.localPosition - start;
    if (delta.distance < 10) return;
    if (delta.dx.abs() > delta.dy.abs()) {
      _move(0, delta.dx > 0 ? 1 : -1);
    } else {
      _move(delta.dy > 0 ? 1 : -1, 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(
          constraints.maxWidth,
          math.max(80.0, constraints.maxHeight - 80),
        );
        return Column(
          children: [
            Expanded(
              child: Center(
                child: GestureDetector(
                  onPanStart: (details) => _swipeStart = details.localPosition,
                  onPanEnd: _handleSwipe,
                  child: SizedBox(
                    key: const ValueKey('crystal-maze-board'),
                    width: size,
                    height: size,
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        crossAxisSpacing: 2,
                        mainAxisSpacing: 2,
                      ),
                      itemCount: 49,
                      itemBuilder: (context, cell) {
                        final row = cell ~/ 7;
                        final col = cell % 7;
                        final isWall = _maze[row][col] == 1;
                        final isPlayer = cell == _player;
                        final isGoal = cell == _goal;
                        final hasShard = _shards.contains(cell) &&
                            !_collected.contains(cell);
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          decoration: BoxDecoration(
                            color: isWall
                                ? const Color(0xFF312A62)
                                : _hintCell == cell
                                    ? const Color(0xFF8D70D7)
                                    : const Color(0xFF131A43),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: isWall
                                  ? const Color(0xFF695BB4)
                                  : const Color(0xFF3C4B84),
                            ),
                          ),
                          child: Center(
                            child: isPlayer
                                ? const Icon(
                                    Icons.person_pin_circle_rounded,
                                    color: Color(0xFF66E9FF),
                                    size: 21,
                                  )
                                : isGoal
                                    ? const Icon(
                                        Icons.flag_rounded,
                                        color: Color(0xFFFF82DE),
                                        size: 18,
                                      )
                                    : hasShard
                                        ? const Icon(
                                            Icons.diamond_rounded,
                                            color: Color(0xFFFFD66B),
                                            size: 15,
                                          )
                                        : null,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Text(
              'SHARDS ${_collected.length}/${_shards.length}  •  MOVES $_moves',
              style: const TextStyle(
                color: Color(0xFFB9C9FF),
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            _CrystalDirectionControls(onMove: _move),
          ],
        );
      },
    );
  }
}

class _CrystalDirectionControls extends StatelessWidget {
  final void Function(int rowDelta, int columnDelta) onMove;

  const _CrystalDirectionControls({required this.onMove});

  @override
  Widget build(BuildContext context) {
    Widget button(String key, IconData icon, int dr, int dc) {
      return SizedBox(
        width: 38,
        height: 32,
        child: IconButton.filledTonal(
          key: ValueKey(key),
          padding: EdgeInsets.zero,
          onPressed: () => onMove(dr, dc),
          icon: Icon(icon, size: 20),
          style: IconButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: const Color(0xFF54468B),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        button('crystal-maze-up', Icons.keyboard_arrow_up, -1, 0),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            button('crystal-maze-left', Icons.keyboard_arrow_left, 0, -1),
            const SizedBox(width: 4),
            button('crystal-maze-down', Icons.keyboard_arrow_down, 1, 0),
            const SizedBox(width: 4),
            button('crystal-maze-right', Icons.keyboard_arrow_right, 0, 1),
          ],
        ),
      ],
    );
  }
}

class _CrystalSlidingPuzzle extends StatefulWidget {
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onHintProgress;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const _CrystalSlidingPuzzle({
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onHintProgress,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<_CrystalSlidingPuzzle> createState() => _CrystalSlidingPuzzleState();
}

class _CrystalSlidingPuzzleState extends State<_CrystalSlidingPuzzle> {
  static const _goal = [1, 2, 3, 4, 5, 6, 7, 8, 0];
  late List<int> _tiles;
  int _moves = 0;
  int? _hintedTile;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _tiles = [1, 2, 3, 4, 5, 6, 0, 7, 8];
    final tiles = snapshotInts(widget.initialState, 'tiles', length: 9);
    if (tiles != null &&
        tiles.toSet().length == 9 &&
        tiles.toSet().containsAll(_goal)) {
      _tiles = tiles;
      _moves = snapshotInt(widget.initialState, 'moves') ?? 0;
      _completed = snapshotBool(widget.initialState, 'completed') ?? false;
    }
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'tiles': _tiles,
      'moves': _moves,
      'completed': _completed,
    });
  }

  @override
  void didUpdateWidget(covariant _CrystalSlidingPuzzle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) _showHint();
  }

  void _showHint() {
    if (_completed) return;
    final blank = _tiles.indexOf(0);
    final hint = switch (blank) {
      6 => 7,
      7 => 8,
      _ => null,
    };
    setState(() => _hintedTile = hint);
  }

  void _tapTile(int index) {
    if (_completed) return;
    final blank = _tiles.indexOf(0);
    final adjacent =
        (index ~/ 3 == blank ~/ 3 && (index % 3 - blank % 3).abs() == 1) ||
            (index % 3 == blank % 3 && (index ~/ 3 - blank ~/ 3).abs() == 1);
    if (!adjacent) {
      widget.onMistake?.call();
      unawaited(FeedbackService.error());
      return;
    }

    widget.onHintProgress?.call();
    setState(() {
      _tiles[blank] = _tiles[index];
      _tiles[index] = 0;
      _moves++;
      _hintedTile = null;
      _completed = _tiles.toString() == _goal.toString();
    });
    _saveState();
    unawaited(FeedbackService.tap());
    if (_completed) widget.onSolved();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                key: const ValueKey('crystal-sliding-board'),
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 7,
                  mainAxisSpacing: 7,
                ),
                itemCount: _tiles.length,
                itemBuilder: (context, index) {
                  final tile = _tiles[index];
                  if (tile == 0) {
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF090D27),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: const Color(0xFF4F4A78),
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFF4F4A78),
                        ),
                      ),
                    );
                  }
                  final hinted = tile == _hintedTile;
                  return GestureDetector(
                    key: ValueKey('crystal-slide-tile-$tile'),
                    onTap: () => _tapTile(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: hinted
                              ? const [
                                  Color(0xFFFFD66B),
                                  Color(0xFFE581CA),
                                ]
                              : const [
                                  Color(0xFF3D397B),
                                  Color(0xFF1B275C),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: hinted
                              ? const Color(0xFFFFE7A8)
                              : const Color(0xFF79E8FF),
                          width: hinted ? 2.5 : 1.4,
                        ),
                        boxShadow: [
                          if (hinted)
                            const BoxShadow(
                              color: Color(0x88FFD66B),
                              blurRadius: 13,
                            ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.diamond_rounded,
                            color: Color(0xFF8BEAFF),
                            size: 23,
                          ),
                          Text(
                            '$tile',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        Text(
          'MOVES $_moves  •  TAP A TILE NEXT TO THE EMPTY SPACE',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFB9C9FF),
            fontSize: 8,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _CrystalMemoryPuzzle extends StatefulWidget {
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onHintProgress;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const _CrystalMemoryPuzzle({
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onHintProgress,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<_CrystalMemoryPuzzle> createState() => _CrystalMemoryPuzzleState();
}

class _CrystalMemoryPuzzleState extends State<_CrystalMemoryPuzzle> {
  static const _icons = [
    Icons.diamond_rounded,
    Icons.auto_awesome_rounded,
    Icons.bolt_rounded,
    Icons.star_rounded,
  ];
  static const _colors = [
    Color(0xFF67E9FF),
    Color(0xFFFF82DE),
    Color(0xFFFFD66B),
    Color(0xFFB69AFF),
  ];
  static const _faces = [0, 1, 2, 3, 0, 1, 2, 3];

  final Set<int> _revealed = {};
  final Set<int> _matched = {};
  Timer? _flipTimer;
  Timer? _hintTimer;
  int? _hintedFace;
  int _moves = 0;
  bool _locked = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    final revealed = snapshotInts(widget.initialState, 'revealed');
    final matched = snapshotInts(widget.initialState, 'matched');
    if (revealed != null &&
        revealed.length <= 2 &&
        revealed.every((face) => face >= 0 && face < _faces.length)) {
      _revealed.addAll(revealed);
    }
    if (matched != null &&
        matched.every((face) => face >= 0 && face < _faces.length)) {
      _matched.addAll(matched);
    }
    _moves = snapshotInt(widget.initialState, 'moves') ?? 0;
    _completed = snapshotBool(widget.initialState, 'completed') ?? false;
    if (_revealed.length == 2 &&
        _faces[_revealed.first] != _faces[_revealed.last]) {
      _locked = true;
      _scheduleFlipTimer();
    }
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'revealed': _revealed.toList(),
      'matched': _matched.toList(),
      'moves': _moves,
      'completed': _completed,
    });
  }

  @override
  void didUpdateWidget(covariant _CrystalMemoryPuzzle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) _showHint();
  }

  @override
  void dispose() {
    _flipTimer?.cancel();
    _hintTimer?.cancel();
    super.dispose();
  }

  void _showHint() {
    if (_completed) return;
    final next = List.generate(_faces.length, (index) => index)
        .firstWhere((index) => !_matched.contains(index), orElse: () => -1);
    if (next < 0) return;
    final face = _faces[next];
    setState(() => _hintedFace = face);
    _hintTimer?.cancel();
    _hintTimer = Timer(const Duration(milliseconds: 1300), () {
      if (mounted) setState(() => _hintedFace = null);
    });
  }

  void _tapCard(int index) {
    if (_completed ||
        _locked ||
        _revealed.contains(index) ||
        _matched.contains(index)) {
      return;
    }

    widget.onHintProgress?.call();
    unawaited(FeedbackService.tap());
    setState(() {
      _hintedFace = null;
      _revealed.add(index);
    });
    if (_revealed.length < 2) {
      _saveState();
      return;
    }

    _moves++;
    final pair = _revealed.toList(growable: false);
    if (_faces[pair[0]] == _faces[pair[1]]) {
      setState(() {
        _matched.addAll(pair);
        _revealed.clear();
        _completed = _matched.length == _faces.length;
      });
      _saveState();
      if (_completed) widget.onSolved();
      return;
    }

    setState(() => _locked = true);
    widget.onMistake?.call();
    unawaited(FeedbackService.error());
    _saveState();
    _scheduleFlipTimer();
  }

  void _scheduleFlipTimer() {
    _flipTimer?.cancel();
    _flipTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      setState(() {
        _revealed.clear();
        _locked = false;
      });
      _saveState();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1.45,
              child: GridView.builder(
                key: const ValueKey('crystal-memory-board'),
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 7,
                  mainAxisSpacing: 7,
                  childAspectRatio: .9,
                ),
                itemCount: _faces.length,
                itemBuilder: (context, index) {
                  final face = _faces[index];
                  final open = _revealed.contains(index) ||
                      _matched.contains(index) ||
                      _hintedFace == face;
                  return GestureDetector(
                    key: ValueKey('crystal-memory-card-$index'),
                    onTap: () => _tapCard(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 170),
                      decoration: BoxDecoration(
                        gradient: open
                            ? LinearGradient(
                                colors: [
                                  _colors[face].withValues(alpha: .85),
                                  const Color(0xFF31265E),
                                ],
                              )
                            : const LinearGradient(
                                colors: [
                                  Color(0xFF332B6A),
                                  Color(0xFF171D48),
                                ],
                              ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _hintedFace == face
                              ? const Color(0xFFFFD66B)
                              : open
                                  ? _colors[face]
                                  : const Color(0xFF8173C9),
                          width: _hintedFace == face ? 2.5 : 1.3,
                        ),
                        boxShadow: [
                          if (_matched.contains(index))
                            BoxShadow(
                              color: _colors[face].withValues(alpha: .35),
                              blurRadius: 10,
                            ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          open ? _icons[face] : Icons.help_outline_rounded,
                          color: open ? Colors.white : const Color(0xFFB69AFF),
                          size: 26,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        Text(
          'MATCHED ${_matched.length ~/ 2}/4  •  MOVES $_moves',
          style: const TextStyle(
            color: Color(0xFFB9C9FF),
            fontSize: 9,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _CrystalMatchThreePuzzle extends StatefulWidget {
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onHintProgress;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const _CrystalMatchThreePuzzle({
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onHintProgress,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<_CrystalMatchThreePuzzle> createState() =>
      _CrystalMatchThreePuzzleState();
}

class _CrystalMatchThreePuzzleState extends State<_CrystalMatchThreePuzzle> {
  static const _colors = [
    Color(0xFF66E9FF),
    Color(0xFFFF82DE),
    Color(0xFFB69AFF),
    Color(0xFFFFD66B),
  ];
  static const _templates = [
    [
      1,
      1,
      0,
      3,
      2,
      0,
      3,
      1,
      0,
      2,
      3,
      0,
      2,
      1,
      3,
      2,
      0,
      3,
      2,
      0,
      0,
      2,
      1,
      3,
      1,
    ],
    [
      0,
      2,
      1,
      3,
      0,
      1,
      1,
      0,
      3,
      2,
      3,
      0,
      2,
      1,
      3,
      2,
      0,
      3,
      2,
      0,
      0,
      2,
      1,
      3,
      1,
    ],
    [
      0,
      2,
      3,
      1,
      0,
      1,
      0,
      2,
      1,
      3,
      3,
      1,
      1,
      0,
      3,
      2,
      0,
      3,
      2,
      0,
      0,
      2,
      1,
      3,
      1,
    ],
  ];

  late List<int?> _board;
  int? _selected;
  (int, int)? _hintSwap;
  int _score = 0;
  int _moves = 0;
  int _refillSeed = 0;
  Set<int> _matchedCells = {};
  bool _resolving = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _board = List<int?>.from(_templates.first);
    final savedBoard = widget.initialState?['board'];
    if (savedBoard is List &&
        savedBoard.length == 25 &&
        savedBoard.every(
          (value) => value == null || value is int && value >= 0 && value < 4,
        )) {
      _board = savedBoard.cast<int?>();
      _score = snapshotInt(widget.initialState, 'score') ?? 0;
      _moves = snapshotInt(widget.initialState, 'moves') ?? 0;
      _refillSeed = snapshotInt(widget.initialState, 'refillSeed') ?? 0;
      final selected = snapshotInt(widget.initialState, 'selected');
      if (selected != null && selected >= 0 && selected < _board.length) {
        _selected = selected;
      }
      final matched = snapshotInts(widget.initialState, 'matchedCells');
      if (matched != null &&
          matched.every((cell) => cell >= 0 && cell < _board.length)) {
        _matchedCells = matched.toSet();
      }
      _resolving = snapshotBool(widget.initialState, 'resolving') ?? false;
      _completed = snapshotBool(widget.initialState, 'completed') ?? false;
      if (_resolving) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_finishMatch(_matchedCells));
        });
      }
    }
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'board': _board,
      'selected': _selected,
      'score': _score,
      'moves': _moves,
      'refillSeed': _refillSeed,
      'matchedCells': _matchedCells.toList(),
      'resolving': _resolving,
      'completed': _completed,
    });
  }

  @override
  void didUpdateWidget(covariant _CrystalMatchThreePuzzle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) _showHint();
  }

  void _showHint() {
    if (_completed) return;
    setState(() => _hintSwap = _findHintSwap(_board));
  }

  (int, int)? _findHintSwap(List<int?> board) {
    for (var index = 0; index < board.length; index++) {
      for (final next in [
        if (index % 5 < 4) index + 1,
        if (index < 20) index + 5,
      ]) {
        final swapped = List<int?>.from(board);
        _swap(swapped, index, next);
        if (_findMatches(swapped).isNotEmpty) return (index, next);
      }
    }

    return null;
  }

  Set<int> _findMatches(List<int?> board) {
    final matches = <int>{};
    for (var row = 0; row < 5; row++) {
      var start = 0;
      while (start < 5) {
        if (board[row * 5 + start] == null) {
          start++;
          continue;
        }
        var end = start + 1;
        while (end < 5 && board[row * 5 + end] == board[row * 5 + start]) {
          end++;
        }
        if (end - start >= 3) {
          for (var col = start; col < end; col++) {
            matches.add(row * 5 + col);
          }
        }
        start = end;
      }
    }
    for (var col = 0; col < 5; col++) {
      var start = 0;
      while (start < 5) {
        if (board[start * 5 + col] == null) {
          start++;
          continue;
        }
        var end = start + 1;
        while (end < 5 && board[end * 5 + col] == board[start * 5 + col]) {
          end++;
        }
        if (end - start >= 3) {
          for (var row = start; row < end; row++) {
            matches.add(row * 5 + col);
          }
        }
        start = end;
      }
    }
    return matches;
  }

  void _swap(List<int?> board, int first, int second) {
    final value = board[first];
    board[first] = board[second];
    board[second] = value;
  }

  void _tapCell(int index) {
    if (_completed || _resolving || _board[index] == null) return;
    if (_selected == null) {
      widget.onHintProgress?.call();
      setState(() {
        _selected = index;
        _hintSwap = null;
      });
      _saveState();
      return;
    }
    if (_selected == index) {
      setState(() => _selected = null);
      _saveState();
      return;
    }

    final first = _selected!;
    final adjacent =
        (first ~/ 5 == index ~/ 5 && (first % 5 - index % 5).abs() == 1) ||
            (first % 5 == index % 5 && (first ~/ 5 - index ~/ 5).abs() == 1);
    if (!adjacent) {
      setState(() => _selected = index);
      _saveState();
      return;
    }

    final swapped = List<int?>.from(_board);
    _swap(swapped, first, index);
    final matches = _findMatches(swapped);
    widget.onHintProgress?.call();
    if (matches.isEmpty) {
      setState(() => _selected = null);
      _saveState();
      widget.onMistake?.call();
      unawaited(FeedbackService.error());
      return;
    }

    unawaited(FeedbackService.tap());
    setState(() {
      _board = swapped;
      _selected = null;
      _hintSwap = null;
      _matchedCells = matches;
      _score += matches.length;
      _moves++;
      _resolving = true;
    });
    _saveState();
    unawaited(_finishMatch(matches));
  }

  Future<void> _finishMatch(Set<int> matches) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    var solved = false;
    setState(() {
      final nextBoard = List<int?>.from(_board);
      for (final index in matches) {
        nextBoard[index] = null;
      }
      _dropAndRefill(nextBoard);
      _board = nextBoard;
      _matchedCells = {};
      _resolving = false;
      _completed = _score >= 9;
      solved = _completed;
      if (!_completed && _findHintSwap(_board) == null) {
        _board = List<int?>.from(_templates[_moves % _templates.length]);
      }
    });
    _saveState();
    if (solved) widget.onSolved();
  }

  void _dropAndRefill(List<int?> board) {
    for (var col = 0; col < 5; col++) {
      final remaining = <int>[];
      for (var row = 4; row >= 0; row--) {
        final value = board[row * 5 + col];
        if (value != null) remaining.add(value);
      }

      var row = 4;
      for (final value in remaining) {
        board[row * 5 + col] = value;
        row--;
      }
      while (row >= 0) {
        board[row * 5 + col] = _nextRefillColor(board, row * 5 + col);
        row--;
      }
    }
  }

  int _nextRefillColor(List<int?> board, int index) {
    for (var offset = 0; offset < _colors.length; offset++) {
      final color = (_refillSeed + offset) % _colors.length;
      board[index] = color;
      if (!_findMatches(board).contains(index)) {
        _refillSeed = (_refillSeed + offset + 1) % _colors.length;
        return color;
      }
    }
    return board[index] = _refillSeed++ % _colors.length;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                key: const ValueKey('crystal-match-three-board'),
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                ),
                itemCount: _board.length,
                itemBuilder: (context, index) {
                  final colorIndex = _board[index];
                  if (colorIndex == null) return const SizedBox.shrink();
                  final color = _colors[colorIndex];
                  final hint = _hintSwap?.$1 == index || _hintSwap?.$2 == index;
                  return GestureDetector(
                    key: ValueKey(
                      hint
                          ? 'crystal-match-hint-$index'
                          : 'crystal-match-cell-$index',
                    ),
                    onTap: () => _tapCell(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            color,
                            color.withValues(alpha: .48),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: _selected == index || hint
                              ? const Color(0xFFFFF0B0)
                              : color.withValues(alpha: .95),
                          width: _selected == index || hint ? 2.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: .28),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          _matchedCells.contains(index)
                              ? Icons.auto_awesome_rounded
                              : Icons.diamond_rounded,
                          color: _matchedCells.contains(index)
                              ? Colors.white
                              : const Color(0xFF1B1943),
                          size: _matchedCells.contains(index) ? 25 : 20,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        Text(
          'SCORE ${math.min(_score, 9)}/9  •  MOVES $_moves  •  SWAP ADJACENT CRYSTALS',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFB9C9FF),
            fontSize: 8,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _CrystalEnergyConnection extends StatefulWidget {
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onHintProgress;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const _CrystalEnergyConnection({
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onHintProgress,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<_CrystalEnergyConnection> createState() =>
      _CrystalEnergyConnectionState();
}

class _CrystalEnergyConnectionState extends State<_CrystalEnergyConnection> {
  static const _routes = [
    _EnergyRoute(
      start: 24,
      goal: 6,
      cells: [24, 18, 12, 6],
      color: Color(0xFF67E9FF),
    ),
    _EnergyRoute(
      start: 2,
      goal: 5,
      cells: [2, 3, 4, 5],
      color: Color(0xFFFF82DE),
    ),
    _EnergyRoute(
      start: 23,
      goal: 35,
      cells: [23, 29, 35],
      color: Color(0xFFFFD66B),
    ),
  ];
  static const _obstacles = {8, 14, 20, 26, 28};

  final Map<int, List<int>> _completedPaths = {};
  final List<int> _activePath = [];
  int? _activePair;
  int? _activeGoal;
  int? _hintCell;
  bool _completed = false;
  Size _boardSize = Size.zero;

  @override
  void initState() {
    super.initState();
    final paths = widget.initialState?['completedPaths'];
    if (paths is Map) {
      for (final entry in paths.entries) {
        final pair = int.tryParse(entry.key.toString());
        final path = entry.value;
        if (pair != null &&
            pair >= 0 &&
            pair < _routes.length &&
            path is List &&
            path.every((cell) => cell is int && cell >= 0 && cell < 36)) {
          _completedPaths[pair] = path.cast<int>();
        }
      }
    }
    final activePair = snapshotInt(widget.initialState, 'activePair');
    final activePath = snapshotInts(widget.initialState, 'activePath');
    if (activePair != null &&
        activePair >= 0 &&
        activePair < _routes.length &&
        activePath != null &&
        activePath.isNotEmpty &&
        activePath.every((cell) => cell >= 0 && cell < 36)) {
      _activePair = activePair;
      _activePath.addAll(activePath);
      final route = _routes[activePair];
      _activeGoal = _activePath.first == route.start ? route.goal : route.start;
    }
    _completed = _completedPaths.length == _routes.length;
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'completedPaths': {
        for (final entry in _completedPaths.entries)
          entry.key.toString(): entry.value,
      },
      'activePair': _activePair,
      'activePath': _activePath,
      'completed': _completed,
    });
  }

  @override
  void didUpdateWidget(covariant _CrystalEnergyConnection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) _showHint();
  }

  void _showHint() {
    if (_completed) return;
    final pair = _activePair ??
        List.generate(_routes.length, (index) => index)
            .firstWhere((index) => !_completedPaths.containsKey(index));
    final route = _routeFromCurrentStart(pair);
    setState(() => _hintCell = PathHintRules.nextCell(route, _activePath));
  }

  List<int> _routeFromCurrentStart(int pair) {
    final route = _routes[pair].cells;
    if (_activePath.isNotEmpty && _activePath.first == route.last) {
      return route.reversed.toList();
    }
    return route;
  }

  int? _cellAt(Offset position) {
    if (_boardSize.isEmpty ||
        position.dx < 0 ||
        position.dy < 0 ||
        position.dx >= _boardSize.width ||
        position.dy >= _boardSize.height) {
      return null;
    }
    final column = (position.dx / (_boardSize.width / 6)).floor();
    final row = (position.dy / (_boardSize.height / 6)).floor();
    return row * 6 + column;
  }

  void _start(Offset position) {
    if (_completed) return;
    final cell = _cellAt(position);
    if (cell == null) return;
    final pair = _routes.indexWhere(
      (route) => route.start == cell || route.goal == cell,
    );
    if (pair < 0) return;

    final route = _routes[pair];
    if (cell == route.start && _completedPaths.containsKey(pair)) {
      _completedPaths.remove(pair);
    } else if (cell == route.goal && _completedPaths.containsKey(pair)) {
      _completedPaths.remove(pair);
    }

    widget.onHintProgress?.call();
    setState(() {
      _activePair = pair;
      _activeGoal = cell == route.start ? route.goal : route.start;
      _activePath
        ..clear()
        ..add(cell);
      _hintCell = null;
    });
    _saveState();
    unawaited(FeedbackService.tap());
  }

  void _update(Offset position) {
    if (_activePair == null) return;
    final cell = _cellAt(position);
    if (cell != null) _extend(cell);
  }

  void _extend(int cell) {
    if (_activePair == null || _activePath.isEmpty) return;
    if (cell == _activePath.last) return;
    if (_activePath.length > 1 && cell == _activePath[_activePath.length - 2]) {
      setState(() => _activePath.removeLast());
      _saveState();
      widget.onHintProgress?.call();
      return;
    }

    final previous = _activePath.last;
    final adjacent =
        (previous ~/ 6 - cell ~/ 6).abs() + (previous % 6 - cell % 6).abs() ==
            1;
    final occupied = _completedPaths.entries.any(
      (entry) => entry.key != _activePair && entry.value.contains(cell),
    );
    final endpointOfOtherPair = _routes.asMap().entries.any(
          (entry) =>
              entry.key != _activePair &&
              (entry.value.start == cell || entry.value.goal == cell),
        );
    if (!adjacent ||
        _obstacles.contains(cell) ||
        occupied ||
        endpointOfOtherPair ||
        _activePath.contains(cell)) {
      widget.onMistake?.call();
      unawaited(FeedbackService.error());
      return;
    }

    widget.onHintProgress?.call();
    setState(() {
      _activePath.add(cell);
      _hintCell = null;
    });
    _saveState();

    if (cell == _activeGoal) {
      final path = List<int>.unmodifiable(_activePath);
      final pair = _activePair!;
      setState(() {
        _completedPaths[pair] = path;
        _activePair = null;
        _activeGoal = null;
        _activePath.clear();
        _completed = _completedPaths.length == _routes.length;
      });
      _saveState();
      unawaited(FeedbackService.success());
      if (_completed) widget.onSolved();
    }
  }

  void _end() {
    if (_activePair == null) return;
    _saveState();
    setState(() {
      _activePair = null;
      _activeGoal = null;
      _activePath.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(
          constraints.maxWidth,
          math.max(80.0, constraints.maxHeight - 38),
        );
        return Column(
          children: [
            Expanded(
              child: Center(
                child: SizedBox(
                  key: const ValueKey('crystal-energy-board'),
                  width: size,
                  height: size,
                  child: LayoutBuilder(
                    builder: (context, boardConstraints) {
                      _boardSize = Size(
                        boardConstraints.maxWidth,
                        boardConstraints.maxHeight,
                      );
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (details) => _start(details.localPosition),
                        onPanUpdate: (details) =>
                            _update(details.localPosition),
                        onPanEnd: (_) => _end(),
                        child: CustomPaint(
                          painter: _EnergyBoardPainter(
                            completedPaths: _completedPaths,
                            activePath: _activePath,
                            hintCell: _hintCell,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Text(
              'CONNECTED ${_completedPaths.length}/${_routes.length}  •  DRAG SOURCE TO MATCHING RECEIVER',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFB9C9FF),
                fontSize: 8,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EnergyRoute {
  final int start;
  final int goal;
  final List<int> cells;
  final Color color;

  const _EnergyRoute({
    required this.start,
    required this.goal,
    required this.cells,
    required this.color,
  });
}

class _EnergyBoardPainter extends CustomPainter {
  final Map<int, List<int>> completedPaths;
  final List<int> activePath;
  final int? hintCell;

  const _EnergyBoardPainter({
    required this.completedPaths,
    required this.activePath,
    required this.hintCell,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const side = 6;
    final cellWidth = size.width / side;
    final cellHeight = size.height / side;
    final radius = math.min(cellWidth, cellHeight) * .27;
    final bounds = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(15)),
      Paint()..color = const Color(0xFF0D1234),
    );

    for (final entry in completedPaths.entries) {
      _drawPath(canvas, entry.value, size,
          _CrystalEnergyConnectionState._routes[entry.key].color);
    }
    if (activePath.isNotEmpty && _activeColor != null) {
      _drawPath(canvas, activePath, size, _activeColor!);
    }

    for (var cell = 0; cell < side * side; cell++) {
      final row = cell ~/ side;
      final col = cell % side;
      final center = Offset((col + .5) * cellWidth, (row + .5) * cellHeight);
      final rect = Rect.fromCenter(
        center: center,
        width: cellWidth * .87,
        height: cellHeight * .87,
      );
      final endpoint = _routeForEndpoint(cell);
      if (endpoint != null) {
        canvas.drawCircle(center, radius, Paint()..color = endpoint.color);
        canvas.drawCircle(
          center,
          radius * .55,
          Paint()..color = const Color(0xFF17183B),
        );
        canvas.drawCircle(
          center,
          radius * .3,
          Paint()..color = endpoint.color.withValues(alpha: .85),
        );
      } else if (_CrystalEnergyConnectionState._obstacles.contains(cell)) {
        final path = Path()
          ..moveTo(center.dx, center.dy - radius)
          ..lineTo(center.dx + radius, center.dy)
          ..lineTo(center.dx, center.dy + radius)
          ..lineTo(center.dx - radius, center.dy)
          ..close();
        canvas.drawPath(path, Paint()..color = const Color(0xFF332B62));
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF7565A8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      } else {
        final color = hintCell == cell
            ? const Color(0xFFFFD66B)
            : const Color(0xFF474B77);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(5)),
          Paint()..color = color.withValues(alpha: hintCell == cell ? .6 : .32),
        );
      }
    }
  }

  Color? get _activeColor {
    if (activePath.isEmpty) return null;
    for (final route in _CrystalEnergyConnectionState._routes) {
      if (route.start == activePath.first || route.goal == activePath.first) {
        return route.color;
      }
    }
    return null;
  }

  _EnergyRoute? _routeForEndpoint(int cell) {
    for (final route in _CrystalEnergyConnectionState._routes) {
      if (route.start == cell || route.goal == cell) return route;
    }
    return null;
  }

  void _drawPath(Canvas canvas, List<int> cells, Size size, Color color) {
    final cellWidth = size.width / 6;
    final cellHeight = size.height / 6;
    final path = Path();
    for (var i = 0; i < cells.length; i++) {
      final row = cells[i] ~/ 6;
      final col = cells[i] % 6;
      final center = Offset((col + .5) * cellWidth, (row + .5) * cellHeight);
      if (i == 0) {
        path.moveTo(center.dx, center.dy);
      } else {
        path.lineTo(center.dx, center.dy);
      }
    }
    final glow = Paint()
      ..color = color.withValues(alpha: .34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.min(cellWidth, cellHeight) * .52
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.min(cellWidth, cellHeight) * .24
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, glow);
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant _EnergyBoardPainter oldDelegate) =>
      oldDelegate.completedPaths != completedPaths ||
      oldDelegate.activePath != activePath ||
      oldDelegate.hintCell != hintCell;
}

class _CrystalLogicPuzzle extends StatefulWidget {
  final int hintTrigger;
  final VoidCallback onSolved;
  final VoidCallback? onMistake;
  final VoidCallback? onHintProgress;
  final Map<String, dynamic>? initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;

  const _CrystalLogicPuzzle({
    required this.hintTrigger,
    required this.onSolved,
    this.onMistake,
    this.onHintProgress,
    this.initialState,
    this.onStateChanged,
  });

  @override
  State<_CrystalLogicPuzzle> createState() => _CrystalLogicPuzzleState();
}

class _CrystalLogicPuzzleState extends State<_CrystalLogicPuzzle> {
  static const _questions = [
    _CrystalSequence(
      label: 'Add 4 each time',
      sequence: [4, 8, 12, 16],
      answer: 20,
      choices: [18, 20, 22, 24],
    ),
    _CrystalSequence(
      label: 'Double the previous number',
      sequence: [3, 6, 12, 24],
      answer: 48,
      choices: [36, 42, 48, 54],
    ),
    _CrystalSequence(
      label: 'Square numbers',
      sequence: [1, 4, 9, 16],
      answer: 25,
      choices: [20, 24, 25, 30],
    ),
  ];

  int _question = 0;
  int? _hintedAnswer;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    final question = snapshotInt(widget.initialState, 'question');
    if (question != null && question >= 0 && question <= _questions.length) {
      _question = question;
    }
    _completed = snapshotBool(widget.initialState, 'completed') ?? false;
  }

  void _saveState() {
    widget.onStateChanged?.call({
      'question': _question,
      'completed': _completed,
    });
  }

  @override
  void didUpdateWidget(covariant _CrystalLogicPuzzle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintTrigger != oldWidget.hintTrigger) {
      setState(() => _hintedAnswer = _questions[_question].answer);
    }
  }

  void _answer(int value) {
    if (_completed) return;
    widget.onHintProgress?.call();
    if (value != _questions[_question].answer) {
      widget.onMistake?.call();
      unawaited(FeedbackService.error());
      setState(() => _hintedAnswer = null);
      return;
    }

    unawaited(FeedbackService.success());
    setState(() {
      _hintedAnswer = null;
      _question++;
      _completed = _question == _questions.length;
    });
    _saveState();
    if (_completed) widget.onSolved();
  }

  @override
  Widget build(BuildContext context) {
    final question = _questions[math.min(_question, _questions.length - 1)];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'CHAMBER ${math.min(_question + 1, _questions.length)}/3',
          style: const TextStyle(
            color: Color(0xFFFFD66B),
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          question.label,
          style: const TextStyle(
            color: Color(0xFFD8D4FF),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 5,
          children: [
            for (final value in question.sequence) _sequenceTile('$value'),
            _sequenceTile(_completed ? '25' : '?', active: true),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in question.choices)
              GestureDetector(
                key: ValueKey('crystal-logic-answer-$value'),
                onTap: () => _answer(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 58,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _hintedAnswer == value
                          ? const [
                              Color(0xFFFFD66B),
                              Color(0xFFAD6FDB),
                            ]
                          : const [
                              Color(0xFF53478D),
                              Color(0xFF272653),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _hintedAnswer == value
                          ? Colors.white
                          : const Color(0xFF89E9FF),
                      width: _hintedAnswer == value ? 2 : 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '$value',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          'CORRECT PATTERNS ${math.min(_question, _questions.length)}/3',
          style: const TextStyle(
            color: Color(0xFFB9C9FF),
            fontSize: 9,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _sequenceTile(String text, {bool active = false}) {
    return Container(
      width: 46,
      height: 45,
      decoration: BoxDecoration(
        color: active ? const Color(0xFF694C9F) : const Color(0xFF20234F),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: active
              ? const Color(0xFFFFD66B)
              : const Color(0xFF67E9FF).withValues(alpha: .65),
        ),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _CrystalSequence {
  final String label;
  final List<int> sequence;
  final int answer;
  final List<int> choices;

  const _CrystalSequence({
    required this.label,
    required this.sequence,
    required this.answer,
    required this.choices,
  });
}
