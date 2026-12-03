import 'package:world_puzzle/core/errors/puzzle_contracts.dart';

/// Directions bitmask: 0 = North (up), 1 = East (right), 2 = South (down), 3 = West (left).
class GravityPathsController implements PuzzleController {
  @override
  final String puzzleId;

  final int gridSize;
  final int parMoves;

  /// Each cell holds a bitmask of open directions (0..15).
  final List<int> _cells;
  int _moves = 0;
  bool _completed = false;
  DateTime? _startedAt;
  Duration _elapsed = Duration.zero;

  GravityPathsController({
    required this.puzzleId,
    required this.gridSize,
    required List<int> initialCells,
    this.parMoves = 6,
  })  : assert(gridSize >= 2),
        assert(initialCells.length == gridSize * gridSize),
        _cells = List<int>.from(initialCells);

  List<int> get cells => List<int>.unmodifiable(_cells);
  int get moves => _moves;
  Duration get elapsed => _elapsed;

  @override
  bool get isCompleted => _completed;

  @override
  void start() {
    _startedAt ??= DateTime.now();
  }

  @override
  void reset() {
    _moves = 0;
    _completed = false;
    _elapsed = Duration.zero;
    _startedAt = DateTime.now();
  }

  static int rotateMaskClockwise(int mask) {
    final rotated = ((mask << 1) & 0x0F) | ((mask >> 3) & 0x01);
    return rotated;
  }

  static bool _hasDir(int mask, int dir) => ((mask >> dir) & 0x01) == 1;
  static int _oppositeDir(int dir) => (dir + 2) % 4;

  static (int dr, int dc) _deltaForDir(int dir) {
    switch (dir) {
      case 0:
        return (-1, 0); // North
      case 1:
        return (0, 1); // East
      case 2:
        return (1, 0); // South
      case 3:
      default:
        return (0, -1); // West
    }
  }

  /// Rotates cell at [index] clockwise and returns [PuzzleResult] once start connects to exit.
  PuzzleResult? rotateCell(int index) {
    if (_completed) {
      return _buildResult();
    }
    _startedAt ??= DateTime.now();
    if (index < 0 || index >= _cells.length) return null;

    _cells[index] = rotateMaskClockwise(_cells[index]);
    _moves += 1;

    if (hasValidPath()) {
      _completed = true;
      _elapsed = DateTime.now().difference(_startedAt!);
      return _buildResult();
    }
    return null;
  }

  bool hasValidPath() {
    final total = gridSize * gridSize;
    const startIdx = 0;
    final goalIdx = total - 1;

    final visited = List<bool>.filled(total, false);
    final queue = <int>[startIdx];
    visited[startIdx] = true;

    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      if (current == goalIdx) return true;

      final r = current ~/ gridSize;
      final c = current % gridSize;
      final curMask = _cells[current];

      for (var dir = 0; dir < 4; dir++) {
        if (!_hasDir(curMask, dir)) continue;
        final (dr, dc) = _deltaForDir(dir);
        final nr = r + dr;
        final nc = c + dc;
        if (nr < 0 || nr >= gridSize || nc < 0 || nc >= gridSize) continue;

        final neighborIdx = nr * gridSize + nc;
        if (visited[neighborIdx]) continue;

        final neighborMask = _cells[neighborIdx];
        if (_hasDir(neighborMask, _oppositeDir(dir))) {
          visited[neighborIdx] = true;
          queue.add(neighborIdx);
        }
      }
    }
    return false;
  }

  PuzzleResult _buildResult() {
    final stars = _moves <= parMoves ? 3 : (_moves <= parMoves + 3 ? 2 : 1);
    return PuzzleResult(
      completed: true,
      moves: _moves,
      elapsed: _elapsed,
      stars: stars,
      xp: 80,
    );
  }

  @override
  void dispose() {}
}