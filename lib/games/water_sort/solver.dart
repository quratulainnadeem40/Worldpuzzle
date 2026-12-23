import 'dart:collection';

import 'models.dart';

/// Recommended `(from, to)` pour move computed by [WaterSortSolver].
class WaterSortHint {
  final int from;
  final int to;

  const WaterSortHint(this.from, this.to);
}

/// Fast priority-bucketed solver used by Hint and level verification.
class WaterSortSolver {
  WaterSortSolver._();

  static const int defaultMaxStates = 8000;

  static String _fingerprint(WaterSortBoard board) {
    final tubeKeys = [
      for (final t in board.tubes)
        '${t.hiddenCount}:${t.colors.map((c) => c.index).join(",")}',
    ]..sort();
    return tubeKeys.join('|');
  }

  static int _heuristicScore(WaterSortBoard board) {
    var score = 0;
    for (final t in board.tubes) {
      if (t.isCompleted) {
        score -= 8;
        continue;
      }
      if (t.isEmpty) {
        score -= 2;
        continue;
      }
      // Count color transitions inside the tube (fewer transitions = closer to solved).
      var transitions = 0;
      for (var i = 1; i < t.colors.length; i++) {
        if (t.colors[i] != t.colors[i - 1]) transitions++;
      }
      score += transitions * 5 + t.hiddenCount * 3;
    }
    return score;
  }

  static List<(WaterSortHint, WaterSortBoard)> _candidateMoves(
    WaterSortBoard board,
  ) {
    final merging = <(WaterSortHint, WaterSortBoard)>[];
    final toEmpty = <(WaterSortHint, WaterSortBoard)>[];

    var usedEmptyTarget = false;
    for (var i = 0; i < board.tubes.length; i++) {
      for (var j = 0; j < board.tubes.length; j++) {
        if (!board.canPour(i, j)) continue;
        final dst = board.tubes[j];
        if (dst.isEmpty) {
          if (usedEmptyTarget) continue;
          usedEmptyTarget = true;
          final (next, _) = board.pour(i, j);
          toEmpty.add((WaterSortHint(i, j), next));
        } else {
          final (next, _) = board.pour(i, j);
          merging.add((WaterSortHint(i, j), next));
        }
      }
      usedEmptyTarget = false;
    }

    return [...merging, ...toEmpty];
  }

  static WaterSortHint? findHint(
    WaterSortBoard start, {
    int maxStates = defaultMaxStates,
  }) {
    if (start.isSolved) return null;

    final seen = <String>{_fingerprint(start)};
    final buckets = SplayTreeMap<int, Queue<(WaterSortBoard, WaterSortHint?)>>();
    buckets[_heuristicScore(start)] = Queue()..add((start, null));

    while (buckets.isNotEmpty && seen.length < maxStates) {
      final key = buckets.firstKey()!;
      final q = buckets[key]!;
      final (state, firstMove) = q.removeFirst();
      if (q.isEmpty) buckets.remove(key);

      for (final (move, next) in _candidateMoves(state)) {
        final effective = firstMove ?? move;
        if (next.isSolved) return effective;
        final fp = _fingerprint(next);
        if (seen.add(fp)) {
          final score = _heuristicScore(next);
          (buckets[score] ??= Queue()).add((next, effective));
          if (seen.length >= maxStates) break;
        }
      }
    }

    // Fallback: return any immediate color-merging pour if budget ran out.
    for (var i = 0; i < start.tubes.length; i++) {
      for (var j = 0; j < start.tubes.length; j++) {
        if (start.canPour(i, j) && !start.tubes[j].isEmpty) {
          return WaterSortHint(i, j);
        }
      }
    }
    return null;
  }

  static bool isSolvable(
    WaterSortBoard start, {
    int maxStates = defaultMaxStates,
  }) {
    if (start.isSolved) return true;

    final seen = <String>{_fingerprint(start)};
    final buckets = SplayTreeMap<int, Queue<WaterSortBoard>>();
    buckets[_heuristicScore(start)] = Queue()..add(start);

    while (buckets.isNotEmpty && seen.length < maxStates) {
      final key = buckets.firstKey()!;
      final q = buckets[key]!;
      final state = q.removeFirst();
      if (q.isEmpty) buckets.remove(key);

      for (final (_, next) in _candidateMoves(state)) {
        if (next.isSolved) return true;
        final fp = _fingerprint(next);
        if (seen.add(fp)) {
          final score = _heuristicScore(next);
          (buckets[score] ??= Queue()).add(next);
          if (seen.length >= maxStates) break;
        }
      }
    }
    return false;
  }
}
