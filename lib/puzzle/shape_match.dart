import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:world_puzzle/puzzle/puzzle_placement.dart';
import 'package:world_puzzle/service/feedback_service.dart';

/// Mars Planet's eight-stage shape-building puzzle.
/// All eight stages use drag-and-drop into matching silhouette slots.
class ShapeMatchWidget extends StatefulWidget {
  final int stage;
  final int hintTrigger;
  final VoidCallback onSolved;

  const ShapeMatchWidget({
    super.key,
    required this.stage,
    required this.hintTrigger,
    required this.onSolved,
  });

  @override
  State<ShapeMatchWidget> createState() => _ShapeMatchWidgetState();
}

class _ShapeMatchWidgetState extends State<ShapeMatchWidget> {
  late PuzzlePlacementState _placement;
  int? _hintedIndex;
  bool _reportedSolved = false;

  _MarsLevel get _level => _marsLevels[(widget.stage - 1).clamp(0, 7).toInt()];
  bool get _isLevelOne => widget.stage == 1;

  @override
  void initState() {
    super.initState();
    _placement = PuzzlePlacementState(pieceCount: _level.pieces.length);
  }

  @override
  void didUpdateWidget(covariant ShapeMatchWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stage != widget.stage) {
      _placement = PuzzlePlacementState(pieceCount: _level.pieces.length);
      _hintedIndex = null;
      _reportedSolved = false;
    }
    if (oldWidget.hintTrigger != widget.hintTrigger) _useHint();
  }

  void _useHint() {
    if (_reportedSolved) return;
    final next =
        List<int>.generate(_level.pieces.length, (index) => index).firstWhere(
      (piece) => !_placement.isPieceCorrect(piece),
      orElse: () => -1,
    );
    if (next < 0) return;
    setState(() => _hintedIndex = next);
  }

  void _dropPiece(int slot, PuzzlePieceDrag drag) {
    if (!_placement.movePiece(drag.pieceId, slot)) return;
    setState(() => _hintedIndex = null);
    if (_placement.isCorrectAtSlot(slot)) {
      FeedbackService.tap();
    } else {
      FeedbackService.error();
    }

    if (_placement.isComplete && !_reportedSolved) {
      _reportedSolved = true;
      widget.onSolved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < 390 || constraints.maxHeight < 540;
        final dense = constraints.maxHeight < 230;
        return Container(
          width: double.infinity,
          height: double.infinity,
          padding: EdgeInsets.all(dense
              ? 7
              : compact
                  ? 9
                  : 13),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4A2634), Color(0xFF252039), Color(0xFF11182D)],
            ),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
                color: const Color(0xFFFFA66F).withValues(alpha: .75),
                width: 1.5),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x553C1727),
                  blurRadius: 18,
                  offset: Offset(0, 7))
            ],
          ),
          child: Column(
            children: [
              _buildPuzzleHeading(compact),
              SizedBox(
                  height: dense
                      ? 4
                      : compact
                          ? 7
                          : 10),
              Expanded(
                  child: _isLevelOne
                      ? _buildLevelOneBoard(compact)
                      : _buildIllustratedBoard(compact)),
              SizedBox(
                  height: dense
                      ? 4
                      : compact
                          ? 7
                          : 10),
              _buildPieceTray(compact, dense: dense),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPuzzleHeading(bool compact) {
    final done = _placement.correctCount;
    return Row(
      children: [
        Container(
          width: compact ? 31 : 36,
          height: compact ? 31 : 36,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient:
                LinearGradient(colors: [Color(0xFFFFA66F), Color(0xFFCE5360)]),
            boxShadow: [BoxShadow(color: Color(0x66FF8A65), blurRadius: 9)],
          ),
          child: const Icon(Icons.extension_rounded,
              color: Colors.white, size: 19),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_level.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 12 : 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .45)),
              const SizedBox(height: 2),
              Text(_level.instruction,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: .68),
                      fontSize: compact ? 9 : 10,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
              color: const Color(0xFF101629),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: const Color(0xFFFFC77B).withValues(alpha: .7))),
          child: Text('$done/${_level.pieces.length}',
              style: const TextStyle(
                  color: Color(0xFFFFD38A),
                  fontSize: 11,
                  fontWeight: FontWeight.w900)),
        ),
      ],
    );
  }

  Widget _buildLevelOneBoard(bool compact) {
    return LayoutBuilder(builder: (context, box) {
      final gap = compact ? 8.0 : 11.0;
      final leftWidth = box.maxWidth * .64;
      return Row(
        children: [
          SizedBox(
            width: leftWidth,
            height: box.maxHeight,
            child: _boardFrame(
              title: 'MATCH THE SHAPES',
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.all(compact ? 6 : 9),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: gap,
                    mainAxisSpacing: gap),
                itemCount: _placement.pieceCount,
                itemBuilder: (context, index) {
                  final expectedPiece = _level.pieces[index];
                  final placedPiece = _placement.pieceAtSlot(index);
                  final shownPiece = placedPiece == null
                      ? expectedPiece
                      : _level.pieces[placedPiece];
                  final isCorrect = _placement.isCorrectAtSlot(index);
                  final hinted = _hintedIndex == index;
                  return DragTarget<PuzzlePieceDrag>(
                    key: ValueKey('mars-slot-$index'),
                    onWillAcceptWithDetails: (details) =>
                        details.data.sourceSlot != index,
                    onAcceptWithDetails: (details) =>
                        _dropPiece(index, details.data),
                    builder: (context, candidates, rejected) {
                      final hovering = candidates.isNotEmpty;
                      final isPlaced = placedPiece != null;
                      final wrong = isPlaced && !isCorrect;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: wrong
                              ? const Color(0xFFB83E55).withValues(alpha: .25)
                              : hovering
                                  ? expectedPiece.color.withValues(alpha: .16)
                                  : isCorrect
                                      ? expectedPiece.color
                                          .withValues(alpha: .18)
                                      : const Color(0xFF10182D),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: wrong
                                ? const Color(0xFFFF7185)
                                : isCorrect || hovering
                                    ? expectedPiece.color
                                    : hinted
                                        ? const Color(0xFFFFD27A)
                                        : expectedPiece.color
                                            .withValues(alpha: .48),
                            width: isCorrect || hovering || hinted || wrong
                                ? 2.2
                                : 1.2,
                          ),
                          boxShadow: isCorrect || hovering || hinted
                              ? [
                                  BoxShadow(
                                    color: hinted
                                        ? const Color(0xFFFFD27A)
                                            .withValues(alpha: .3)
                                        : expectedPiece.color
                                            .withValues(alpha: .22),
                                    blurRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (placedPiece == null)
                              Center(
                                child: _ShapeArtwork(
                                  kind: expectedPiece.kind,
                                  color: expectedPiece.color
                                      .withValues(alpha: .30),
                                  size: compact ? 37 : 49,
                                  silhouette: true,
                                ),
                              )
                            else
                              Draggable<PuzzlePieceDrag>(
                                key: ValueKey('mars-board-piece-$placedPiece'),
                                data: PuzzlePieceDrag(
                                  pieceId: placedPiece,
                                  sourceSlot: index,
                                ),
                                maxSimultaneousDrags: 1,
                                feedback: Material(
                                  color: Colors.transparent,
                                  child: _trayPiece(shownPiece, compact,
                                      enlarged: true),
                                ),
                                childWhenDragging: Opacity(
                                  opacity: .2,
                                  child: _ShapeArtwork(
                                    kind: shownPiece.kind,
                                    color: shownPiece.color,
                                    size: compact ? 37 : 49,
                                  ),
                                ),
                                child: Center(
                                  child: _ShapeArtwork(
                                    kind: shownPiece.kind,
                                    color: shownPiece.color,
                                    size: compact ? 37 : 49,
                                  ),
                                ),
                              ),
                            if (wrong)
                              const Align(
                                alignment: Alignment.topRight,
                                child: Icon(Icons.error_rounded,
                                    color: Color(0xFFFF7185), size: 18),
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
          SizedBox(width: gap),
          Expanded(
            child: _boardFrame(
              title: 'PICK A PIECE',
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(_level.pieces.length, (index) {
                  final piece = _level.pieces[index];
                  final isPlaced = _placement.isPiecePlaced(index);
                  final hinted = _hintedIndex == index;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: isPlaced
                          ? AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: const Color(0xFF10182D),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: piece.color.withValues(alpha: .35)),
                              ),
                              child: Center(
                                child: Icon(
                                  _placement.isPieceCorrect(index)
                                      ? Icons.check_rounded
                                      : Icons.error_rounded,
                                  color: _placement.isPieceCorrect(index)
                                      ? const Color(0xFF8DE6B1)
                                      : const Color(0xFFFF7185),
                                ),
                              ),
                            )
                          : Draggable<PuzzlePieceDrag>(
                              key: ValueKey('mars-piece-$index'),
                              data: PuzzlePieceDrag(
                                  pieceId: index, sourceSlot: null),
                              maxSimultaneousDrags: 1,
                              feedback: Material(
                                color: Colors.transparent,
                                child: _trayPiece(piece, compact,
                                    enlarged: true, hinted: hinted),
                              ),
                              childWhenDragging: Opacity(
                                opacity: .22,
                                child: _levelOneTrayPiece(piece, compact,
                                    hinted: hinted),
                              ),
                              child: _levelOneTrayPiece(piece, compact,
                                  hinted: hinted),
                            ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _levelOneTrayPiece(_PuzzlePiece piece, bool compact,
      {bool hinted = false}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: double.infinity,
      decoration: BoxDecoration(
        color: hinted
            ? piece.color.withValues(alpha: .22)
            : const Color(0xFF10182D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hinted
              ? const Color(0xFFFFD27A)
              : piece.color.withValues(alpha: .35),
          width: hinted ? 2 : 1,
        ),
      ),
      child: Center(
        child: _ShapeArtwork(
          kind: piece.kind,
          color: piece.color,
          size: compact ? 27 : 34,
        ),
      ),
    );
  }

  Widget _buildIllustratedBoard(bool compact) {
    return LayoutBuilder(builder: (context, box) {
      final count = _level.pieces.length;
      final columns = _level.columns;
      final ratio = columns == 2 ? 1.28 : (count == 5 ? 1.12 : 1.05);
      return _boardFrame(
        title: _level.boardTitle,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(compact ? 7 : 10),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: compact ? 7 : 10,
            mainAxisSpacing: compact ? 7 : 10,
            childAspectRatio: ratio,
          ),
          itemCount: count,
          itemBuilder: (context, visualIndex) {
            final pieceIndex = _level.targetOrder[visualIndex];
            final piece = _level.pieces[pieceIndex];
            return _buildDropSlot(piece, pieceIndex, compact);
          },
        ),
      );
    });
  }

  Widget _boardFrame({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.only(top: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF11182B).withValues(alpha: .8),
        borderRadius: BorderRadius.circular(18),
        border:
            Border.all(color: const Color(0xFFFFB37B).withValues(alpha: .42)),
      ),
      child: Column(
        children: [
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(title,
                  style: const TextStyle(
                      color: Color(0xFFFFD49A),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .8))),
          const SizedBox(height: 4),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildDropSlot(_PuzzlePiece piece, int index, bool compact) {
    final placedPiece = _placement.pieceAtSlot(index);
    final shownPiece = placedPiece == null ? piece : _level.pieces[placedPiece];
    final isPlaced = placedPiece != null;
    final isCorrect = _placement.isCorrectAtSlot(index);
    final wrong = isPlaced && !isCorrect;
    final hinted = _hintedIndex == index;
    return DragTarget<PuzzlePieceDrag>(
      key: ValueKey('mars-slot-$index'),
      onWillAcceptWithDetails: (details) => details.data.sourceSlot != index,
      onAcceptWithDetails: (details) => _dropPiece(index, details.data),
      builder: (context, candidates, rejected) {
        final hovering = candidates.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: wrong
                ? const Color(0xFFB83E55).withValues(alpha: .25)
                : hovering
                    ? piece.color.withValues(alpha: .16)
                    : isCorrect
                        ? piece.color.withValues(alpha: .18)
                        : hinted
                            ? const Color(0xFFFFD27A).withValues(alpha: .12)
                            : const Color(0xFF20243A),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
                color: wrong
                    ? const Color(0xFFFF7185)
                    : hinted
                        ? const Color(0xFFFFD27A)
                        : isCorrect || hovering
                            ? piece.color
                            : piece.color.withValues(alpha: .5),
                width: isCorrect || hovering || wrong || hinted ? 2 : 1.3),
            boxShadow: hovering || isCorrect || hinted
                ? [
                    BoxShadow(
                        color: hinted
                            ? const Color(0xFFFFD27A).withValues(alpha: .3)
                            : piece.color.withValues(alpha: .2),
                        blurRadius: 10)
                  ]
                : null,
          ),
          child: Stack(
            children: [
              if (!isPlaced)
                Center(
                  child: _ShapeArtwork(
                    kind: piece.kind,
                    color: piece.color.withValues(alpha: .25),
                    size: compact ? 35 : 45,
                    silhouette: true,
                  ),
                )
              else
                Draggable<PuzzlePieceDrag>(
                  key: ValueKey('mars-board-piece-$placedPiece'),
                  data: PuzzlePieceDrag(
                    pieceId: placedPiece,
                    sourceSlot: index,
                  ),
                  maxSimultaneousDrags: 1,
                  feedback: Material(
                    color: Colors.transparent,
                    child: _trayPiece(shownPiece, compact, enlarged: true),
                  ),
                  childWhenDragging: Opacity(
                    opacity: .2,
                    child: Center(
                      child: _ShapeArtwork(
                        kind: shownPiece.kind,
                        color: shownPiece.color,
                        size: compact ? 35 : 45,
                      ),
                    ),
                  ),
                  child: Center(
                    child: _ShapeArtwork(
                      kind: shownPiece.kind,
                      color: shownPiece.color,
                      size: compact ? 35 : 45,
                    ),
                  ),
                ),
              if (isCorrect)
                const Positioned(
                    right: 0,
                    top: 0,
                    child: Icon(Icons.check_circle_rounded,
                        color: Color(0xFF8DE6B1), size: 17)),
              if (wrong)
                const Positioned(
                    right: 0,
                    top: 0,
                    child: Icon(Icons.error_rounded,
                        color: Color(0xFFFF7185), size: 17)),
              if (hovering && !isPlaced)
                const Positioned(
                    right: 0,
                    top: 0,
                    child: Icon(Icons.add_circle_rounded,
                        color: Color(0xFFFFD27A), size: 16)),
              if (hinted && !isCorrect)
                const Positioned(
                    right: 0,
                    top: 0,
                    child: Icon(Icons.lightbulb_rounded,
                        color: Color(0xFFFFD27A), size: 16)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPieceTray(bool compact, {bool dense = false}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: dense
            ? 4
            : compact
                ? 7
                : 9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1528).withValues(alpha: .95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.touch_app_rounded,
                color: Color(0xFFFFD27A),
                size: 15,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'DRAG THE PIECES INTO THE MATCHING SLOTS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .76),
                    fontSize: compact ? 8 : 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .25,
                  ),
                ),
              ),
            ],
          ),
          if (!_isLevelOne) ...[
            SizedBox(height: dense ? 4 : 7),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: dense
                  ? 5
                  : compact
                      ? 7
                      : 10,
              runSpacing: dense ? 4 : 6,
              children: List.generate(_level.pieces.length, (index) {
                final piece = _level.pieces[index];
                final hinted = _hintedIndex == index;
                if (_placement.isPiecePlaced(index)) {
                  return _trayPiece(piece, compact,
                      dense: dense,
                      child: Icon(
                        _placement.isPieceCorrect(index)
                            ? Icons.check_rounded
                            : Icons.error_rounded,
                        color: _placement.isPieceCorrect(index)
                            ? const Color(0xFF8DE6B1)
                            : const Color(0xFFFF7185),
                        size: 18,
                      ));
                }
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Draggable<PuzzlePieceDrag>(
                      key: ValueKey('mars-piece-$index'),
                      data: PuzzlePieceDrag(pieceId: index, sourceSlot: null),
                      maxSimultaneousDrags: 1,
                      feedback: Material(
                          color: Colors.transparent,
                          child: _trayPiece(piece, compact,
                              dense: dense, enlarged: true)),
                      childWhenDragging: Opacity(
                          opacity: .22,
                          child: _trayPiece(piece, compact, dense: dense)),
                      child: _trayPiece(piece, compact,
                          dense: dense, hinted: hinted),
                    ),
                    if (hinted)
                      const Positioned(
                        top: -5,
                        right: -3,
                        child: Icon(
                          Icons.lightbulb_rounded,
                          color: Color(0xFFFFD27A),
                          size: 17,
                        ),
                      ),
                  ],
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _trayPiece(
    _PuzzlePiece piece,
    bool compact, {
    bool dense = false,
    Widget? child,
    bool enlarged = false,
    bool hinted = false,
  }) {
    final size = (compact ? 43.0 : 51.0) * (enlarged ? 1.12 : 1);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          piece.color.withValues(alpha: .25),
          piece.color.withValues(alpha: .08)
        ], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: hinted
              ? const Color(0xFFFFD27A)
              : piece.color.withValues(alpha: .75),
          width: hinted ? 2.2 : 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: hinted
                ? const Color(0x66FFD27A)
                : piece.color.withValues(alpha: .13),
            blurRadius: hinted ? 10 : 7,
          )
        ],
      ),
      child: Center(
          child: child ??
              _ShapeArtwork(
                  kind: piece.kind,
                  color: piece.color,
                  size: compact ? 28 : 34)),
    );
  }
}

enum _ShapeKind {
  circle,
  triangle,
  star,
  square,
  diamond,
  hexagon,
  pentagon,
  heart,
  cow,
  cat,
  fish,
  butterfly,
  rocket,
  truck,
  train,
  airplane,
  car,
  moon,
  sun,
  planet,
  comet,
  key,
  crown,
  gift
}

class _PuzzlePiece {
  final String name;
  final _ShapeKind kind;
  final Color color;
  const _PuzzlePiece(this.name, this.kind, this.color);
}

class _MarsLevel {
  final String title;
  final String instruction;
  final String boardTitle;
  final int columns;
  final List<_PuzzlePiece> pieces;
  final List<int> targetOrder;
  const _MarsLevel(this.title, this.instruction, this.boardTitle, this.columns,
      this.pieces, this.targetOrder);
}

const _marsLevels = <_MarsLevel>[
  _MarsLevel('LEVEL 1 • SHAPE BASICS', 'Learn six basic shapes',
      'SHAPE MATCH BOARD', 2, [
    _PuzzlePiece('Circle', _ShapeKind.circle, Color(0xFFFF75A8)),
    _PuzzlePiece('Triangle', _ShapeKind.triangle, Color(0xFFFFC857)),
    _PuzzlePiece('Star', _ShapeKind.star, Color(0xFF8EE3A8)),
    _PuzzlePiece('Square', _ShapeKind.square, Color(0xFF69CFFF)),
    _PuzzlePiece('Diamond', _ShapeKind.diamond, Color(0xFFB8A0FF)),
    _PuzzlePiece('Pentagon', _ShapeKind.pentagon, Color(0xFFFFA76B)),
  ], [
    0,
    1,
    2,
    3,
    4,
    5
  ]),
  _MarsLevel('LEVEL 2 • SHAPE GARAGE', 'Fit the shapes into the toy garage',
      'GARAGE SHAPE SLOTS', 2, [
    _PuzzlePiece('Circle', _ShapeKind.circle, Color(0xFFFF75A8)),
    _PuzzlePiece('Triangle', _ShapeKind.triangle, Color(0xFFFFC857)),
    _PuzzlePiece('Diamond', _ShapeKind.diamond, Color(0xFF69CFFF)),
    _PuzzlePiece('Hexagon', _ShapeKind.hexagon, Color(0xFF8EE3A8)),
    _PuzzlePiece('Pentagon', _ShapeKind.pentagon, Color(0xFFB8A0FF)),
    _PuzzlePiece('Heart', _ShapeKind.heart, Color(0xFFFF75A8)),
  ], [
    2,
    0,
    3,
    1,
    5,
    4
  ]),
  _MarsLevel('LEVEL 3 • BUILD A FARM', 'Complete the friendly farm animals',
      'FARM ANIMAL SILHOUETTES', 2, [
    _PuzzlePiece('Cow', _ShapeKind.cow, Color(0xFFFFD5A6)),
    _PuzzlePiece('Cat', _ShapeKind.cat, Color(0xFFFFA76B)),
    _PuzzlePiece('Fish', _ShapeKind.fish, Color(0xFF69CFFF)),
    _PuzzlePiece('Butterfly', _ShapeKind.butterfly, Color(0xFFB8A0FF)),
    _PuzzlePiece('Star', _ShapeKind.star, Color(0xFFFFD16E)),
    _PuzzlePiece('Heart', _ShapeKind.heart, Color(0xFFFF75A8)),
  ], [
    2,
    0,
    3,
    1,
    5,
    4
  ]),
  _MarsLevel('LEVEL 4 • LITTLE VEHICLES', 'Place each vehicle in its outline',
      'TOY VEHICLE BOARD', 2, [
    _PuzzlePiece('Truck', _ShapeKind.truck, Color(0xFFFF9B67)),
    _PuzzlePiece('Train', _ShapeKind.train, Color(0xFF69CFFF)),
    _PuzzlePiece('Car', _ShapeKind.car, Color(0xFF8EE3A8)),
    _PuzzlePiece('Airplane', _ShapeKind.airplane, Color(0xFFFFD16E)),
    _PuzzlePiece('Rocket', _ShapeKind.rocket, Color(0xFFB8A0FF)),
    _PuzzlePiece('Star', _ShapeKind.star, Color(0xFFFF75A8)),
  ], [
    1,
    3,
    0,
    2,
    4,
    5
  ]),
  _MarsLevel('LEVEL 5 • SPACE CREW', 'Complete the space explorer set',
      'SPACE SHAPE SLOTS', 3, [
    _PuzzlePiece('Rocket', _ShapeKind.rocket, Color(0xFFFF9B67)),
    _PuzzlePiece('Moon', _ShapeKind.moon, Color(0xFFFFD16E)),
    _PuzzlePiece('Sun', _ShapeKind.sun, Color(0xFFFFA75E)),
    _PuzzlePiece('Planet', _ShapeKind.planet, Color(0xFFB8A0FF)),
    _PuzzlePiece('Comet', _ShapeKind.comet, Color(0xFF69CFFF)),
    _PuzzlePiece('Star', _ShapeKind.star, Color(0xFF8EE3A8)),
    _PuzzlePiece('Hexagon', _ShapeKind.hexagon, Color(0xFFFF75A8)),
    _PuzzlePiece('Diamond', _ShapeKind.diamond, Color(0xFFFFC857)),
  ], [
    3,
    0,
    4,
    1,
    2,
    5,
    7,
    6,
  ]),
  _MarsLevel('LEVEL 6 • TOY WORKSHOP', 'Match the objects to their shadows',
      'WORKSHOP SHADOW BOARD', 3, [
    _PuzzlePiece('Key', _ShapeKind.key, Color(0xFFFFD16E)),
    _PuzzlePiece('Crown', _ShapeKind.crown, Color(0xFFB8A0FF)),
    _PuzzlePiece('Gift', _ShapeKind.gift, Color(0xFFFF75A8)),
    _PuzzlePiece('Truck', _ShapeKind.truck, Color(0xFFFF9B67)),
    _PuzzlePiece('Fish', _ShapeKind.fish, Color(0xFF69CFFF)),
    _PuzzlePiece('Star', _ShapeKind.star, Color(0xFF8EE3A8)),
    _PuzzlePiece('Airplane', _ShapeKind.airplane, Color(0xFFFFA76B)),
    _PuzzlePiece('Heart', _ShapeKind.heart, Color(0xFFFF75A8)),
  ], [
    2,
    4,
    0,
    5,
    3,
    1,
    7,
    6,
  ]),
  _MarsLevel('LEVEL 7 • COSMIC BUILDER', 'Fit the final cosmic shapes',
      'COSMIC SILHOUETTE BOARD', 3, [
    _PuzzlePiece('Rocket', _ShapeKind.rocket, Color(0xFFFF9B67)),
    _PuzzlePiece('Planet', _ShapeKind.planet, Color(0xFFB8A0FF)),
    _PuzzlePiece('Butterfly', _ShapeKind.butterfly, Color(0xFF8EE3A8)),
    _PuzzlePiece('Moon', _ShapeKind.moon, Color(0xFFFFD16E)),
    _PuzzlePiece('Truck', _ShapeKind.truck, Color(0xFF69CFFF)),
    _PuzzlePiece('Heart', _ShapeKind.heart, Color(0xFFFF75A8)),
    _PuzzlePiece('Comet', _ShapeKind.comet, Color(0xFF68CFF4)),
    _PuzzlePiece('Sun', _ShapeKind.sun, Color(0xFFFFC857)),
  ], [
    4,
    1,
    0,
    3,
    5,
    2,
    7,
    6,
  ]),
  _MarsLevel('LEVEL 8 • MARS GRAND FINALE',
      'Complete the whole Mars collection', 'FINAL PUZZLE BOARD', 3, [
    _PuzzlePiece('Cow', _ShapeKind.cow, Color(0xFFFFD5A6)),
    _PuzzlePiece('Rocket', _ShapeKind.rocket, Color(0xFFFF9B67)),
    _PuzzlePiece('Train', _ShapeKind.train, Color(0xFF69CFFF)),
    _PuzzlePiece('Planet', _ShapeKind.planet, Color(0xFFB8A0FF)),
    _PuzzlePiece('Star', _ShapeKind.star, Color(0xFFFFD16E)),
    _PuzzlePiece('Butterfly', _ShapeKind.butterfly, Color(0xFF8EE3A8)),
    _PuzzlePiece('Moon', _ShapeKind.moon, Color(0xFFFFA75E)),
    _PuzzlePiece('Comet', _ShapeKind.comet, Color(0xFF69CFFF)),
  ], [
    1,
    4,
    0,
    5,
    2,
    3,
    6,
    7,
  ]),
];

class _ShapeArtwork extends StatelessWidget {
  final _ShapeKind kind;
  final Color color;
  final double size;
  final bool silhouette;
  const _ShapeArtwork(
      {required this.kind,
      required this.color,
      required this.size,
      this.silhouette = false});

  @override
  Widget build(BuildContext context) => SizedBox(
      width: size * 1.25,
      height: size * 1.25,
      child: CustomPaint(painter: _ShapePainter(kind, color, silhouette)));
}

class _ShapePainter extends CustomPainter {
  final _ShapeKind kind;
  final Color color;
  final bool silhouette;
  _ShapePainter(this.kind, this.color, this.silhouette);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 100;
    canvas.save();
    canvas.translate(
        (size.width - 100 * scale) / 2, (size.height - 100 * scale) / 2);
    canvas.scale(scale);
    final fill = Paint()
      ..color = silhouette ? color.withValues(alpha: .18) : color
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = silhouette ? 5 : 2.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final path = _pathFor(kind);
    if (path != null) {
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    } else {
      _paintComposite(canvas, fill, stroke);
    }
    if (!silhouette) {
      final shine = Paint()
        ..color = Colors.white.withValues(alpha: .24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawArc(const Rect.fromLTWH(22, 18, 38, 25), math.pi * 1.05,
          math.pi * .65, false, shine);
    }
    canvas.restore();
  }

  Path? _pathFor(_ShapeKind k) {
    switch (k) {
      case _ShapeKind.circle:
        return Path()..addOval(const Rect.fromLTWH(12, 12, 76, 76));
      case _ShapeKind.triangle:
        return Path()
          ..moveTo(50, 10)
          ..lineTo(91, 86)
          ..lineTo(9, 86)
          ..close();
      case _ShapeKind.square:
        return Path()
          ..addRRect(RRect.fromRectAndRadius(
              const Rect.fromLTWH(13, 13, 74, 74), const Radius.circular(9)));
      case _ShapeKind.diamond:
        return Path()
          ..moveTo(50, 7)
          ..lineTo(92, 50)
          ..lineTo(50, 93)
          ..lineTo(8, 50)
          ..close();
      case _ShapeKind.hexagon:
        return _polygon(6, 50, 50, 43, -math.pi / 2);
      case _ShapeKind.pentagon:
        return _polygon(5, 50, 50, 43, -math.pi / 2);
      case _ShapeKind.star:
        return _starPath();
      case _ShapeKind.heart:
        return Path()
          ..moveTo(50, 88)
          ..cubicTo(38, 76, 8, 55, 12, 32)
          ..cubicTo(16, 8, 42, 8, 50, 29)
          ..cubicTo(62, 5, 89, 12, 89, 37)
          ..cubicTo(89, 58, 64, 78, 50, 88)
          ..close();
      case _ShapeKind.moon:
        return Path()
          ..moveTo(72, 12)
          ..cubicTo(27, 12, 12, 76, 54, 88)
          ..cubicTo(28, 94, 7, 73, 9, 48)
          ..cubicTo(11, 20, 40, 3, 72, 12)
          ..close();
      default:
        return null;
    }
  }

  Path _polygon(int sides, double cx, double cy, double radius, double start) {
    final path = Path();
    for (var i = 0; i < sides; i++) {
      final a = start + (2 * math.pi * i / sides);
      final p = Offset(cx + math.cos(a) * radius, cy + math.sin(a) * radius);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  Path _starPath() {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? 45.0 : 20.0;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final p =
          Offset(50 + math.cos(angle) * radius, 50 + math.sin(angle) * radius);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  void _paintComposite(Canvas canvas, Paint fill, Paint stroke) {
    void shape(Path path) {
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }

    void oval(Rect rect) {
      canvas.drawOval(rect, fill);
      canvas.drawOval(rect, stroke);
    }

    switch (kind) {
      case _ShapeKind.cow:
        // Friendly side-view cow: body, head, ears, legs and tail.
        oval(const Rect.fromLTWH(17, 34, 62, 39));
        shape(Path()
          ..moveTo(65, 39)
          ..lineTo(77, 26)
          ..lineTo(91, 31)
          ..lineTo(91, 62)
          ..lineTo(76, 70)
          ..lineTo(64, 61)
          ..close());
        shape(Path()
          ..moveTo(77, 29)
          ..lineTo(76, 17)
          ..lineTo(85, 25)
          ..close());
        shape(Path()
          ..moveTo(88, 30)
          ..lineTo(96, 21)
          ..lineTo(94, 36)
          ..close());
        for (final x in [28.0, 65.0]) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(x, 65, 9, 25), const Radius.circular(3)),
              fill);
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(x, 65, 9, 25), const Radius.circular(3)),
              stroke);
        }
        canvas.drawLine(const Offset(18, 42), const Offset(7, 28), stroke);
        oval(const Rect.fromLTWH(78, 46, 5, 5));
        break;
      case _ShapeKind.cat:
        oval(const Rect.fromLTWH(23, 37, 54, 48));
        shape(Path()
          ..moveTo(27, 46)
          ..lineTo(27, 12)
          ..lineTo(48, 31)
          ..close());
        shape(Path()
          ..moveTo(54, 31)
          ..lineTo(77, 12)
          ..lineTo(77, 47)
          ..close());
        canvas.drawArc(
            const Rect.fromLTWH(59, 43, 35, 37),
            -math.pi / 2,
            math.pi * 1.35,
            false,
            stroke
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7);
        break;
      case _ShapeKind.fish:
        oval(const Rect.fromLTWH(13, 25, 65, 50));
        shape(Path()
          ..moveTo(75, 50)
          ..lineTo(96, 29)
          ..lineTo(96, 71)
          ..close());
        canvas.drawCircle(
            const Offset(34, 43), 4, Paint()..color = Colors.white);
        break;
      case _ShapeKind.butterfly:
        oval(const Rect.fromLTWH(44, 20, 12, 62));
        oval(const Rect.fromLTWH(8, 13, 38, 39));
        oval(const Rect.fromLTWH(54, 13, 38, 39));
        oval(const Rect.fromLTWH(14, 53, 31, 30));
        oval(const Rect.fromLTWH(55, 53, 31, 30));
        canvas.drawLine(const Offset(48, 23), const Offset(35, 7), stroke);
        canvas.drawLine(const Offset(52, 23), const Offset(65, 7), stroke);
        break;
      case _ShapeKind.rocket:
        shape(Path()
          ..moveTo(50, 5)
          ..cubicTo(74, 26, 77, 53, 65, 76)
          ..lineTo(35, 76)
          ..cubicTo(23, 53, 26, 26, 50, 5)
          ..close());
        shape(Path()
          ..moveTo(35, 61)
          ..lineTo(14, 83)
          ..lineTo(37, 78)
          ..close());
        shape(Path()
          ..moveTo(65, 61)
          ..lineTo(86, 83)
          ..lineTo(63, 78)
          ..close());
        oval(const Rect.fromLTWH(39, 32, 22, 22));
        break;
      case _ShapeKind.truck:
        shape(Path()
          ..moveTo(8, 32)
          ..lineTo(58, 32)
          ..lineTo(58, 48)
          ..lineTo(85, 48)
          ..lineTo(95, 63)
          ..lineTo(95, 79)
          ..lineTo(8, 79)
          ..close());
        oval(const Rect.fromLTWH(20, 68, 19, 19));
        oval(const Rect.fromLTWH(68, 68, 19, 19));
        break;
      case _ShapeKind.train:
        shape(Path()
          ..moveTo(12, 26)
          ..lineTo(76, 26)
          ..lineTo(89, 43)
          ..lineTo(89, 78)
          ..lineTo(12, 78)
          ..close());
        oval(const Rect.fromLTWH(22, 67, 17, 17));
        oval(const Rect.fromLTWH(64, 67, 17, 17));
        canvas.drawRect(const Rect.fromLTWH(25, 36, 18, 18), fill);
        canvas.drawRect(const Rect.fromLTWH(25, 36, 18, 18), stroke);
        canvas.drawRect(const Rect.fromLTWH(53, 36, 18, 18), fill);
        canvas.drawRect(const Rect.fromLTWH(53, 36, 18, 18), stroke);
        break;
      case _ShapeKind.airplane:
        shape(Path()
          ..moveTo(49, 5)
          ..lineTo(60, 39)
          ..lineTo(93, 56)
          ..lineTo(93, 66)
          ..lineTo(60, 60)
          ..lineTo(60, 87)
          ..lineTo(72, 94)
          ..lineTo(72, 99)
          ..lineTo(50, 91)
          ..lineTo(28, 99)
          ..lineTo(28, 94)
          ..lineTo(40, 87)
          ..lineTo(40, 60)
          ..lineTo(7, 66)
          ..lineTo(7, 56)
          ..lineTo(40, 39)
          ..close());
        break;
      case _ShapeKind.car:
        shape(Path()
          ..moveTo(13, 56)
          ..lineTo(25, 36)
          ..lineTo(68, 36)
          ..lineTo(86, 56)
          ..lineTo(93, 62)
          ..lineTo(93, 78)
          ..lineTo(8, 78)
          ..lineTo(8, 62)
          ..close());
        oval(const Rect.fromLTWH(20, 67, 18, 18));
        oval(const Rect.fromLTWH(65, 67, 18, 18));
        break;
      case _ShapeKind.sun:
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final p1 = Offset(50 + math.cos(a) * 34, 50 + math.sin(a) * 34);
          final p2 = Offset(50 + math.cos(a) * 47, 50 + math.sin(a) * 47);
          canvas.drawLine(p1, p2, stroke..strokeWidth = 7);
        }
        oval(const Rect.fromLTWH(24, 24, 52, 52));
        break;
      case _ShapeKind.planet:
        oval(const Rect.fromLTWH(20, 20, 60, 60));
        canvas.drawOval(
            const Rect.fromLTWH(4, 39, 92, 23), stroke..strokeWidth = 8);
        break;
      case _ShapeKind.comet:
        shape(Path()
          ..moveTo(17, 78)
          ..lineTo(48, 50)
          ..lineTo(40, 35)
          ..lineTo(59, 41)
          ..lineTo(76, 12)
          ..lineTo(67, 47)
          ..lineTo(85, 61)
          ..lineTo(62, 60)
          ..lineTo(42, 88)
          ..lineTo(45, 67)
          ..close());
        break;
      case _ShapeKind.key:
        oval(const Rect.fromLTWH(9, 18, 45, 45));
        canvas.drawCircle(
            const Offset(31, 40), 12, Paint()..color = const Color(0xFF22243A));
        canvas.drawRect(const Rect.fromLTWH(48, 37, 43, 12), fill);
        canvas.drawRect(const Rect.fromLTWH(48, 37, 43, 12), stroke);
        canvas.drawRect(const Rect.fromLTWH(74, 48, 9, 15), fill);
        canvas.drawRect(const Rect.fromLTWH(74, 48, 9, 15), stroke);
        break;
      case _ShapeKind.crown:
        shape(Path()
          ..moveTo(8, 28)
          ..lineTo(29, 46)
          ..lineTo(48, 14)
          ..lineTo(68, 46)
          ..lineTo(92, 27)
          ..lineTo(83, 82)
          ..lineTo(17, 82)
          ..close());
        break;
      case _ShapeKind.gift:
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(15, 37, 70, 51), const Radius.circular(5)),
            fill);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(15, 37, 70, 51), const Radius.circular(5)),
            stroke);
        canvas.drawRect(const Rect.fromLTWH(44, 37, 12, 51), stroke);
        canvas.drawRect(const Rect.fromLTWH(10, 29, 80, 13), fill);
        canvas.drawRect(const Rect.fromLTWH(10, 29, 80, 13), stroke);
        canvas.drawOval(const Rect.fromLTWH(28, 13, 22, 18), stroke);
        canvas.drawOval(const Rect.fromLTWH(50, 13, 22, 18), stroke);
        break;
      default:
        oval(const Rect.fromLTWH(15, 15, 70, 70));
    }
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.color != color ||
      oldDelegate.silhouette != silhouette;
}
