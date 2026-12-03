abstract class PuzzleController {
  String get puzzleId;
  bool get isCompleted;
  void start();
  void reset();
  void dispose();
}

class PuzzleResult {
  final bool completed;
  final int moves;
  final Duration elapsed;
  final int stars;
  final int xp;

  const PuzzleResult({
    required this.completed,
    required this.moves,
    required this.elapsed,
    required this.stars,
    required this.xp,
  });
}