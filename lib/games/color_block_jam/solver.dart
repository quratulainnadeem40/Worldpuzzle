import 'dart:collection';
import 'dart:math';

import 'models.dart';

/// A recommended next drag action computed by the Color Block Jam solver.
class JamHintMove {
  final String pieceId;
  final int targetRow;
  final int targetCol;
  final EdgeSide? exitSide;

  const JamHintMove({
    required this.pieceId,
    required this.targetRow,
    required this.targetCol,
    this.exitSide,
  });
}

/// Priority-bucketed BFS solver used by Hint and level verification.
class JamSolver {
  JamSolver._();

  static const int defaultMaxStates = 10000;

  static String _fingerprint(JamBoardState board) {
    final items = [
      for (final b in board.blocks)
        '${b.id}:${b.row},${b.col},${b.color.index},${b.freezeRemaining},${b.innerColor?.index ?? -1}',
    ]..sort();
    return items.join('|');
  }

  static int _priorityBucket(JamBoardState board) {
    var score = board.blocks.length * 4;
    for (final b in board.blocks) {
      if (b.hasLayer) score += 2;
      if (b.isFrozen) score += 1;
    }
    return score;
  }

  /// Enumerates every single-block drag outcome from [board], including
  /// sliding into an immediate exit gate along any reachable wall cell.
  static List<(JamHintMove, JamBoardState)> nextStates(JamBoardState board) {
    final outcomes = <(JamHintMove, JamBoardState)>[];
    final exits = <(JamHintMove, JamBoardState)>[];
    final slides = <(JamHintMove, JamBoardState)>[];

    for (final piece in board.blocks) {
      if (piece.isFrozen) continue;

      final visitedCells = <Point<int>>{Point<int>(piece.row, piece.col)};
      final cellQueue = Queue<Point<int>>()
        ..add(Point<int>(piece.row, piece.col));

      while (cellQueue.isNotEmpty) {
        final cur = cellQueue.removeFirst();
        final movedPiece = piece.copyWith(row: cur.x, col: cur.y);

        // Check gate exits from this reachable position.
        for (final side in EdgeSide.values) {
          if (board.matchingExitGate(movedPiece, side) != null) {
            final afterMove = (cur.x == piece.row && cur.y == piece.col)
                ? board
                : board.withMovedBlock(piece.id, cur.x, cur.y);
            exits.add((
              JamHintMove(
                pieceId: piece.id,
                targetRow: cur.x,
                targetCol: cur.y,
                exitSide: side,
              ),
              afterMove.applyExit(piece.id),
            ));
          }
        }

        // Record resting slide destination if moved from start.
        if (cur.x != piece.row || cur.y != piece.col) {
          slides.add((
            JamHintMove(
              pieceId: piece.id,
              targetRow: cur.x,
              targetCol: cur.y,
            ),
            board.withMovedBlock(piece.id, cur.x, cur.y),
          ));
        }

        // Expand 1 orthogonal step in allowed axes.
        const dirs = <(int, int, bool)>[
          (-1, 0, false),
          (1, 0, false),
          (0, -1, true),
          (0, 1, true),
        ];
        for (final (dr, dc, isHorizontal) in dirs) {
          if (!piece.allowsAxis(horizontal: isHorizontal)) continue;
          final nr = cur.x + dr;
          final nc = cur.y + dc;
          final nextPt = Point<int>(nr, nc);
          if (visitedCells.contains(nextPt)) continue;
          if (board.canOccupy(piece, nr, nc)) {
            visitedCells.add(nextPt);
            cellQueue.add(nextPt);
          }
        }
      }
    }

    outcomes.addAll(exits);
    outcomes.addAll(slides);
    return outcomes;
  }

  /// Finds the first move of a winning solution sequence, or null if none
  /// is found within [maxStates].
  static JamHintMove? findBestNextMove(
    JamBoardState start, {
    int maxStates = defaultMaxStates,
  }) {
    if (start.isSolved) return null;

    final seen = <String>{_fingerprint(start)};
    final buckets = SplayTreeMap<int, Queue<(JamBoardState, JamHintMove?)>>();
    buckets[_priorityBucket(start)] = Queue()..add((start, null));

    while (buckets.isNotEmpty && seen.length < maxStates) {
      final minKey = buckets.firstKey()!;
      final q = buckets[minKey]!;
      final (state, firstMove) = q.removeFirst();
      if (q.isEmpty) buckets.remove(minKey);

      for (final (move, next) in nextStates(state)) {
        final effectiveFirst = firstMove ?? move;
        if (next.isSolved) return effectiveFirst;

        final key = _fingerprint(next);
        if (seen.add(key)) {
          final bucketKey = _priorityBucket(next);
          (buckets[bucketKey] ??= Queue()).add((next, effectiveFirst));
          if (seen.length >= maxStates) break;
        }
      }
    }

    for (final (move, _) in nextStates(start)) {
      if (move.exitSide != null) return move;
    }
    return null;
  }

  /// Returns true if [board] has a complete winning path within [maxStates].
  static bool isSolvable(
    JamBoardState board, {
    int maxStates = 12000,
  }) {
    if (board.isSolved) return true;
    final seen = <String>{_fingerprint(board)};
    final buckets = SplayTreeMap<int, Queue<JamBoardState>>();
    buckets[_priorityBucket(board)] = Queue()..add(board);

    while (buckets.isNotEmpty && seen.length < maxStates) {
      final minKey = buckets.firstKey()!;
      final q = buckets[minKey]!;
      final state = q.removeFirst();
      if (q.isEmpty) buckets.remove(minKey);

      for (final (_, next) in nextStates(state)) {
        if (next.isSolved) return true;
        final key = _fingerprint(next);
        if (seen.add(key)) {
          final bucketKey = _priorityBucket(next);
          (buckets[bucketKey] ??= Queue()).add(next);
          if (seen.length >= maxStates) break;
        }
      }
    }
    return false;
  }
}
