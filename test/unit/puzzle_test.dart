import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/features/puzzles/gravity/gravity_controller.dart';

void main() {
  group('GravityPathsController', () {
    test('rotateMaskClockwise cycles 4-bit direction mask accurately', () {
      // North (1 = 0001) -> East (2 = 0010) -> South (4 = 0100) -> West (8 = 1000) -> North (1)
      expect(GravityPathsController.rotateMaskClockwise(1), 2);
      expect(GravityPathsController.rotateMaskClockwise(2), 4);
      expect(GravityPathsController.rotateMaskClockwise(4), 8);
      expect(GravityPathsController.rotateMaskClockwise(8), 1);
    });

    test('solves 2x2 path when tiles connect start (0) to exit (3)', () {
      // Grid 2x2:
      // [0] East (2)  -> [1] South (4) + West (8) = 12 (initially rotated to 6: East+South)
      // [2] 0         -> [3] North (1)
      final controller = GravityPathsController(
        puzzleId: 'grav_test_01',
        gridSize: 2,
        initialCells: [2, 6, 0, 1],
        parMoves: 2,
      );

      controller.start();
      expect(controller.isCompleted, isFalse);

      // Rotate cell 1 clockwise: 6 (0110: East+South) -> 12 (1100: South+West)
      final result = controller.rotateCell(1);
      expect(result, isNotNull);
      expect(result!.completed, isTrue);
      expect(result.moves, 1);
      expect(result.stars, 3);
      expect(controller.isCompleted, isTrue);
    });

    test('reset restores moves and completion state', () {
      final controller = GravityPathsController(
        puzzleId: 'grav_test_02',
        gridSize: 2,
        initialCells: [2, 6, 0, 1],
      );

      controller.rotateCell(1);
      expect(controller.isCompleted, isTrue);

      controller.reset();
      expect(controller.isCompleted, isFalse);
      expect(controller.moves, 0);
    });
  });
}