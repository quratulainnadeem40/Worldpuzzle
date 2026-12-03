import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/features/daily/daily_puzzle_generator.dart';
import 'package:world_puzzle/features/puzzles/gravity/gravity_controller.dart';

void main() {
  test('DailyPuzzleGenerator is deterministic for the same calendar date', () {
    final d1 = DateTime(2026, 12, 3, 9, 0);
    final d2 = DateTime(2026, 12, 3, 21, 30);

    final p1 = DailyPuzzleGenerator.forDate(d1);
    final p2 = DailyPuzzleGenerator.forDate(d2);

    expect(p1.levelId, p2.levelId);
    expect(p1.sequence, p2.sequence);
  });

  test('GravityPathsController detects valid path from top-left to bottom-right', () {
    // 2x2 grid:
    // Cell 0 (top-left): East (2) -> rotated once clockwise becomes South (4)
    // Cell 1 (top-right): 0
    // Cell 2 (bottom-left): North (1) -> rotated once clockwise becomes East (2)
    // Cell 3 (bottom-right): West (8)
    final ctrl = GravityPathsController(
      puzzleId: 'grav_01',
      gridSize: 2,
      initialCells: [2, 0, 1, 8],
    );

    expect(ctrl.hasValidPath(), isFalse);

    // Rotate cell 0 -> mask 4 (South)
    expect(ctrl.rotateCell(0), isNull);
    // Rotate cell 2 -> mask 2 (East), connecting 0 -> 2 -> 3
    final solved = ctrl.rotateCell(2);

    expect(solved, isNotNull);
    expect(solved!.completed, isTrue);
    expect(ctrl.moves, 2);
  });
}