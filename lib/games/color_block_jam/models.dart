import 'dart:math';

import 'package:flutter/material.dart';

/// Vibrant candy colors used by both blocks and exit gates.
enum BlockColor {
  red,
  blue,
  green,
  yellow,
  purple,
  cyan,
}

extension BlockColorStyle on BlockColor {
  String get label => switch (this) {
        BlockColor.red => 'Red',
        BlockColor.blue => 'Blue',
        BlockColor.green => 'Green',
        BlockColor.yellow => 'Gold',
        BlockColor.purple => 'Purple',
        BlockColor.cyan => 'Cyan',
      };

  Color get face => switch (this) {
        BlockColor.red => const Color(0xFFF43F5E),
        BlockColor.blue => const Color(0xFF3B82F6),
        BlockColor.green => const Color(0xFF10B981),
        BlockColor.yellow => const Color(0xFFF59E0B),
        BlockColor.purple => const Color(0xFFA855F7),
        BlockColor.cyan => const Color(0xFF06B6D4),
      };

  Color get highlight => switch (this) {
        BlockColor.red => const Color(0xFFFDA4AF),
        BlockColor.blue => const Color(0xFF93C5FD),
        BlockColor.green => const Color(0xFF6EE7B7),
        BlockColor.yellow => const Color(0xFFFDE68A),
        BlockColor.purple => const Color(0xFFD8B4FE),
        BlockColor.cyan => const Color(0xFF67E8F9),
      };

  Color get shadow => switch (this) {
        BlockColor.red => const Color(0xFF9F1239),
        BlockColor.blue => const Color(0xFF1D4ED8),
        BlockColor.green => const Color(0xFF047857),
        BlockColor.yellow => const Color(0xFFB45309),
        BlockColor.purple => const Color(0xFF6B21A8),
        BlockColor.cyan => const Color(0xFF0E7490),
      };
}

/// Outer perimeter side where a colored exit gate can sit.
enum EdgeSide {
  top,
  right,
  bottom,
  left,
}

extension EdgeSideDelta on EdgeSide {
  int get dRow => switch (this) {
        EdgeSide.top => -1,
        EdgeSide.bottom => 1,
        EdgeSide.left || EdgeSide.right => 0,
      };

  int get dCol => switch (this) {
        EdgeSide.left => -1,
        EdgeSide.right => 1,
        EdgeSide.top || EdgeSide.bottom => 0,
      };

  bool get isHorizontal => this == EdgeSide.left || this == EdgeSide.right;
}

/// Optional directional restriction on a block.
enum AxisLock {
  none,
  horizontal,
  vertical,
}

/// Colored gate along one wall of the board.
class GateSpec {
  final EdgeSide side;
  final int start;
  final int length;
  final BlockColor color;

  const GateSpec({
    required this.side,
    required this.start,
    required this.length,
    required this.color,
  });

  int get endExclusive => start + length;

  bool coversSpan(int spanStart, int spanEndInclusive) {
    return spanStart >= start && spanEndInclusive < endExclusive;
  }
}

/// A polyomino block piece sitting at integer grid coordinates `(row, col)`.
class BlockPiece {
  final String id;
  final BlockColor color;
  final List<Point<int>> cells;
  final int row;
  final int col;
  final AxisLock axisLock;
  final int freezeRemaining;
  final BlockColor? innerColor;

  const BlockPiece({
    required this.id,
    required this.color,
    required this.cells,
    required this.row,
    required this.col,
    this.axisLock = AxisLock.none,
    this.freezeRemaining = 0,
    this.innerColor,
  });

  bool get isFrozen => freezeRemaining > 0;
  bool get hasLayer => innerColor != null;

  Iterable<Point<int>> get occupiedCells sync* {
    for (final offset in cells) {
      yield Point<int>(row + offset.x, col + offset.y);
    }
  }

  int get minOffsetRow => cells.map((c) => c.x).reduce(min);
  int get maxOffsetRow => cells.map((c) => c.x).reduce(max);
  int get minOffsetCol => cells.map((c) => c.y).reduce(min);
  int get maxOffsetCol => cells.map((c) => c.y).reduce(max);

  int get minRow => row + minOffsetRow;
  int get maxRow => row + maxOffsetRow;
  int get minCol => col + minOffsetCol;
  int get maxCol => col + maxOffsetCol;

  int get cellRows => maxOffsetRow - minOffsetRow + 1;
  int get cellCols => maxOffsetCol - minOffsetCol + 1;

  bool allowsAxis({required bool horizontal}) {
    if (isFrozen) return false;
    return switch (axisLock) {
      AxisLock.none => true,
      AxisLock.horizontal => horizontal,
      AxisLock.vertical => !horizontal,
    };
  }

  BlockPiece copyWith({
    BlockColor? color,
    int? row,
    int? col,
    int? freezeRemaining,
    BlockColor? innerColor,
    bool clearInnerColor = false,
  }) {
    return BlockPiece(
      id: id,
      color: color ?? this.color,
      cells: cells,
      row: row ?? this.row,
      col: col ?? this.col,
      axisLock: axisLock,
      freezeRemaining: freezeRemaining ?? this.freezeRemaining,
      innerColor: clearInnerColor ? null : (innerColor ?? this.innerColor),
    );
  }
}

/// Static level definition for Color Block Jam.
class JamLevel {
  final int number;
  final String title;
  final String subtitle;
  final int rows;
  final int cols;
  final int timeLimitSeconds;
  final List<Point<int>> fixedObstacles;
  final List<GateSpec> gates;
  final List<BlockPiece> blocks;
  final bool isProcedural;

  const JamLevel({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.rows,
    required this.cols,
    required this.timeLimitSeconds,
    this.fixedObstacles = const [],
    required this.gates,
    required this.blocks,
    this.isProcedural = false,
  });

  JamBoardState initialBoard() => JamBoardState(
        rows: rows,
        cols: cols,
        fixedObstacles: fixedObstacles.toSet(),
        gates: gates,
        blocks: blocks,
      );
}

/// Pure, immutable game board engine for collision, sliding, and gate exits.
class JamBoardState {
  final int rows;
  final int cols;
  final Set<Point<int>> fixedObstacles;
  final List<GateSpec> gates;
  final List<BlockPiece> blocks;

  const JamBoardState({
    required this.rows,
    required this.cols,
    required this.fixedObstacles,
    required this.gates,
    required this.blocks,
  });

  bool get isSolved => blocks.isEmpty;

  BlockPiece? blockById(String id) {
    for (final block in blocks) {
      if (block.id == id) return block;
    }
    return null;
  }

  /// Returns true if moving [piece] to ([nextRow], [nextCol]) is inside the board
  /// and hits neither [fixedObstacles] nor any other block.
  bool canOccupy(BlockPiece piece, int nextRow, int nextCol) {
    final occupiedByOthers = <Point<int>>{};
    for (final other in blocks) {
      if (other.id == piece.id) continue;
      occupiedByOthers.addAll(other.occupiedCells);
    }

    for (final offset in piece.cells) {
      final r = nextRow + offset.x;
      final c = nextCol + offset.y;
      if (r < 0 || r >= rows || c < 0 || c >= cols) return false;
      final pt = Point<int>(r, c);
      if (fixedObstacles.contains(pt)) return false;
      if (occupiedByOthers.contains(pt)) return false;
    }
    return true;
  }

  /// Maximum integer steps [piece] can slide in unit direction ([dRow], [dCol]).
  int maxStepsInDirection(BlockPiece piece, int dRow, int dCol) {
    if (dRow == 0 && dCol == 0) return 0;
    if (dCol != 0 && !piece.allowsAxis(horizontal: true)) return 0;
    if (dRow != 0 && !piece.allowsAxis(horizontal: false)) return 0;

    var steps = 0;
    while (canOccupy(
      piece,
      piece.row + dRow * (steps + 1),
      piece.col + dCol * (steps + 1),
    )) {
      steps++;
    }
    return steps;
  }

  /// Moves [pieceId] to ([nextRow], [nextCol]) without changing other state.
  JamBoardState withMovedBlock(String pieceId, int nextRow, int nextCol) {
    return JamBoardState(
      rows: rows,
      cols: cols,
      fixedObstacles: fixedObstacles,
      gates: gates,
      blocks: [
        for (final b in blocks)
          if (b.id == pieceId) b.copyWith(row: nextRow, col: nextCol) else b,
      ],
    );
  }

  /// Returns the matching [GateSpec] on [side] if [piece] is flush against that
  /// wall, fits completely inside the gate span, has an unobstructed exit path,
  /// and matches the gate's color.
  GateSpec? matchingExitGate(BlockPiece piece, EdgeSide side) {
    if (piece.isFrozen) return null;
    if (!piece.allowsAxis(horizontal: side.isHorizontal)) return null;

    final touchesWall = switch (side) {
      EdgeSide.top => piece.minRow == 0,
      EdgeSide.bottom => piece.maxRow == rows - 1,
      EdgeSide.left => piece.minCol == 0,
      EdgeSide.right => piece.maxCol == cols - 1,
    };
    if (!touchesWall) return null;

    final (spanStart, spanEnd) = switch (side) {
      EdgeSide.top || EdgeSide.bottom => (piece.minCol, piece.maxCol),
      EdgeSide.left || EdgeSide.right => (piece.minRow, piece.maxRow),
    };

    GateSpec? matched;
    for (final gate in gates) {
      if (gate.side == side &&
          gate.color == piece.color &&
          gate.coversSpan(spanStart, spanEnd)) {
        matched = gate;
        break;
      }
    }
    if (matched == null) return null;

    // Ensure every occupied cell of the piece has an unobstructed ray to the
    // board edge on `side` so notches/L-shapes cannot pass through blockers.
    final occupiedByOthers = <Point<int>>{};
    for (final other in blocks) {
      if (other.id == piece.id) continue;
      occupiedByOthers.addAll(other.occupiedCells);
    }

    for (final cell in piece.occupiedCells) {
      var r = cell.x + side.dRow;
      var c = cell.y + side.dCol;
      while (r >= 0 && r < rows && c >= 0 && c < cols) {
        final pt = Point<int>(r, c);
        if (fixedObstacles.contains(pt) || occupiedByOthers.contains(pt)) {
          return null;
        }
        r += side.dRow;
        c += side.dCol;
      }
    }

    return matched;
  }

  /// Applies clearing or layer-peeling [pieceId] through its matching gate.
  /// Removing a block melts 1 freeze count on all remaining frozen blocks.
  JamBoardState applyExit(String pieceId) {
    final target = blockById(pieceId);
    if (target == null) return this;

    if (target.hasLayer) {
      return JamBoardState(
        rows: rows,
        cols: cols,
        fixedObstacles: fixedObstacles,
        gates: gates,
        blocks: [
          for (final b in blocks)
            if (b.id == pieceId)
              b.copyWith(color: target.innerColor, clearInnerColor: true)
            else
              b,
        ],
      );
    }

    return JamBoardState(
      rows: rows,
      cols: cols,
      fixedObstacles: fixedObstacles,
      gates: gates,
      blocks: [
        for (final b in blocks)
          if (b.id != pieceId)
            b.isFrozen
                ? b.copyWith(freezeRemaining: max(0, b.freezeRemaining - 1))
                : b,
      ],
    );
  }
}
