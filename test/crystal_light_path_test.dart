import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/crystal_light_path_model.dart';

void main() {
  group('Crystal Light Path handcrafted levels', () {
    test('all eight level solution configurations activate every target', () {
      expect(crystalLevels, hasLength(8));

      for (final level in crystalLevels) {
        expect(
          CrystalLightEngine.isSolvedConfiguration(level),
          isTrue,
          reason: 'Level ${level.number} (${level.name}) must be solvable.',
        );
      }
    });

    test('every level has unique name and at least one target', () {
      final names = crystalLevels.map((level) => level.name).toSet();
      expect(names, hasLength(8));

      for (final level in crystalLevels) {
        expect(
          level.elements
              .where((element) => element.type == CrystalElementType.target)
              .isNotEmpty,
          isTrue,
          reason: 'Level ${level.number} must contain a target crystal.',
        );
      }
    });

    test('all configured rotatable elements have valid orientations', () {
      for (final level in crystalLevels) {
        for (final element in level.elements.where((e) => e.isRotatable)) {
          expect(element.initialRotation, inInclusiveRange(0, 1));
          expect(element.solutionRotation, inInclusiveRange(0, 1));
        }
      }
    });

    test('ray tracing terminates for every starting configuration', () {
      for (final level in crystalLevels) {
        final startingRotations = {
          for (final element in level.elements)
            if (element.isRotatable)
              element.point.key: element.initialRotation,
        };
        final result = CrystalLightEngine.trace(level, startingRotations);

        expect(
          result.beams.length,
          lessThan(CrystalLightEngine.maxSteps),
          reason: 'Level ${level.number} ray tracing must terminate.',
        );
      }
    });

    test('a target only activates for a matching beam colour', () {
      const level = CrystalLevel(
        number: 1,
        name: 'Colour Check',
        difficulty: 'TEST',
        instruction: 'Test colour matching.',
        rows: 3,
        columns: 3,
        emitters: [
          CrystalEmitter(
            point: CrystalPoint(1, 0),
            direction: BeamDirection.right,
            color: CrystalColor.pink,
          ),
        ],
        elements: [
          CrystalElement(
            type: CrystalElementType.target,
            point: CrystalPoint(1, 2),
            color: CrystalColor.cyan,
          ),
        ],
      );

      final result = CrystalLightEngine.trace(level, const {});

      expect(result.activatedTargets, isEmpty);
      expect(result.wrongTargets, contains('1:2'));
    });
  });
}
