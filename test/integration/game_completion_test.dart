import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/features/puzzles/gravity/gravity_controller.dart';
import 'package:world_puzzle/features/settings/seting_flag.dart';

void main() {
  group('Game Completion & Settings Flags', () {
    test('SettingsFlags reads sound and haptics toggles safely from maps and null', () {
      expect(SettingsFlags.soundEnabled(null), isTrue);
      expect(SettingsFlags.hapticsEnabled(null), isTrue);

      final custom = {
        'soundEnabled': false,
        'hapticsEnabled': true,
      };
      expect(SettingsFlags.soundEnabled(custom), isFalse);
      expect(SettingsFlags.hapticsEnabled(custom), isTrue);
    });

    test('GravityPathsController awards 3 stars when solved within parMoves', () {
      final controller = GravityPathsController(
        puzzleId: 'ch_grav_par_test',
        gridSize: 2,
        initialCells: [2, 6, 0, 1],
        parMoves: 1,
      );

      final result = controller.rotateCell(1);
      expect(result, isNotNull);
      expect(result!.completed, isTrue);
      expect(result.moves, 1);
      expect(result.stars, 3);
    });
  });
}