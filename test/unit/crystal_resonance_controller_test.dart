import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle_game/features/puzzles/crystal/crystal_resonance_controller.dart';
import 'package:world_puzzle_game/features/worlds/domain/world_level_models.dart';

void main() {
  test('CrystalResonanceController solves valid sequence and resets on wrong tap', () {
    final level = SeedCatalog.crystalHavenLevels.first; // sequence [0, 2]
    final controller = CrystalResonanceController(level: level);
    controller.start();

    final wrongRes = controller.tapCrystal(1);
    expect(wrongRes, isNull);
    expect(controller.status, CrystalPuzzleStatus.wrongInput);
    expect(controller.isCompleted, isFalse);

    expect(controller.tapCrystal(0), isNull);
    final solvedRes = controller.tapCrystal(2);

    expect(solvedRes, isNotNull);
    expect(solvedRes!.completed, isTrue);
    expect(solvedRes.xp, level.baseXp);
    expect(controller.isCompleted, isTrue);
  });
}