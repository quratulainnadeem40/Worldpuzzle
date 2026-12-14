import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/model/crystal_light_path_model.dart';

void main() {
  group('Crystal Light Path handcrafted levels', () {
    test('all three final core phases activate every matching receiver', () {
      expect(crystalCorePhases, hasLength(3));

      for (final phase in crystalCorePhases) {
        final rotations = {
          for (final element in phase.elements)
            if (element.isRotatable)
              element.point.key: element.solutionRotation,
        };
        final result = CrystalLightEngine.trace(phase, rotations);
        final targets = phase.elements
            .where((element) => element.type == CrystalElementType.target)
            .map((element) => element.point.key)
            .toSet();

        expect(result.activatedTargets, targets, reason: phase.name);
        expect(result.wrongTargets, isEmpty, reason: phase.name);
      }
    });

    test('core phases have distinct deterministic layouts', () {
      final layouts = crystalCorePhases
          .map(
            (phase) => [
              phase.name,
              for (final emitter in phase.emitters)
                '${emitter.point.key}:${emitter.direction}:${emitter.color}',
              for (final element in phase.elements)
                '${element.type}:${element.point.key}:${element.color}:${element.secondaryColor}',
            ].join('|'),
          )
          .toSet();

      expect(layouts, hasLength(3));
    });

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

    test('generated levels remain unique and solvable beyond the original set',
        () {
      final stages = [9, 10, 15, 21, 33, 60, 100, 250];
      final levels = stages.map(crystalLevelForStage).toList();
      final signatures = levels
          .map((level) => [
                level.name,
                '${level.rows}x${level.columns}',
                for (final emitter in level.emitters)
                  '${emitter.point.key}:${emitter.direction}:${emitter.color}',
                for (final element in level.elements)
                  '${element.type}:${element.point.key}:${element.initialRotation}',
              ].join('|'))
          .toSet();

      expect(signatures, hasLength(stages.length));
      for (final level in levels) {
        expect(level.number, greaterThan(8));
        expect(
          CrystalLightEngine.isSolvedConfiguration(level),
          isTrue,
          reason: '${level.name} must be solvable.',
        );
        final positions = <String>{};
        for (final element in level.elements) {
          expect(element.point.row, inInclusiveRange(0, level.rows - 1));
          expect(element.point.column, inInclusiveRange(0, level.columns - 1));
          expect(positions.add(element.point.key), isTrue);
        }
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

    test('levels have valid, non-overlapping elements and distinct designs',
        () {
      final designs = <String>{};

      for (final level in crystalLevels) {
        final positions = <String>{};
        for (final element in level.elements) {
          expect(element.point.row, inInclusiveRange(0, level.rows - 1));
          expect(element.point.column, inInclusiveRange(0, level.columns - 1));
          expect(
            positions.add(element.point.key),
            isTrue,
            reason: '${level.name} has two elements in one cell.',
          );
        }
        for (final emitter in level.emitters) {
          expect(
            positions.contains(emitter.point.key),
            isFalse,
            reason: '${level.name} overlaps an emitter and element.',
          );
        }

        final design = [
          level.rows,
          level.columns,
          for (final emitter in level.emitters)
            '${emitter.point.key}:${emitter.direction}:${emitter.color}',
          for (final element in level.elements)
            '${element.type}:${element.point.key}:${element.color}:${element.portalId}',
        ].join('|');
        expect(designs.add(design), isTrue);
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
            if (element.isRotatable) element.point.key: element.initialRotation,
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

    test('mirror orientations reflect the beam in opposite directions', () {
      const level = CrystalLevel(
        number: 1,
        name: 'Mirror Test',
        difficulty: 'TEST',
        instruction: 'Test mirror rotation.',
        rows: 3,
        columns: 3,
        emitters: [
          CrystalEmitter(
            point: CrystalPoint(1, 0),
            direction: BeamDirection.right,
            color: CrystalColor.cyan,
          ),
        ],
        elements: [
          CrystalElement(
            type: CrystalElementType.mirror,
            point: CrystalPoint(1, 1),
          ),
          CrystalElement(
            type: CrystalElementType.target,
            point: CrystalPoint(0, 1),
            color: CrystalColor.cyan,
          ),
        ],
      );

      final slash = CrystalLightEngine.trace(level, const {'1:1': 0});
      final backslash = CrystalLightEngine.trace(level, const {'1:1': 1});

      expect(slash.activatedTargets, contains('0:1'));
      expect(backslash.activatedTargets, isEmpty);
      expect(backslash.wrongTargets, isEmpty);
    });

    test('prisms split color and portals illuminate both ends', () {
      final rainbow = crystalLevels[2];
      final rainbowRotations = {
        for (final element in rainbow.elements)
          if (element.isRotatable) element.point.key: element.solutionRotation,
      };
      final rainbowResult = CrystalLightEngine.trace(
        rainbow,
        rainbowRotations,
      );
      expect(rainbowResult.activatedTargets, {'3:6', '6:2'});

      final portalLevel = crystalLevels[3];
      final portalRotations = {
        for (final element in portalLevel.elements)
          if (element.isRotatable) element.point.key: element.solutionRotation,
      };
      final portalResult = CrystalLightEngine.trace(
        portalLevel,
        portalRotations,
      );
      expect(portalResult.activatedTargets, contains('0:5'));
      expect(portalResult.visitedCells, contains('1:5'));
    });

    test('obstacles stop beams and loops terminate on repeated ray states', () {
      const blocked = CrystalLevel(
        number: 1,
        name: 'Obstacle Test',
        difficulty: 'TEST',
        instruction: 'Test obstacle blocking.',
        rows: 3,
        columns: 3,
        emitters: [
          CrystalEmitter(
            point: CrystalPoint(1, 0),
            direction: BeamDirection.right,
            color: CrystalColor.cyan,
          ),
        ],
        elements: [
          CrystalElement(
            type: CrystalElementType.obstacle,
            point: CrystalPoint(1, 1),
          ),
          CrystalElement(
            type: CrystalElementType.target,
            point: CrystalPoint(1, 2),
            color: CrystalColor.cyan,
          ),
        ],
      );
      expect(CrystalLightEngine.trace(blocked, const {}).activatedTargets,
          isEmpty);

      const loop = CrystalLevel(
        number: 1,
        name: 'Loop Test',
        difficulty: 'TEST',
        instruction: 'Test loop protection.',
        rows: 3,
        columns: 3,
        emitters: [
          CrystalEmitter(
            point: CrystalPoint(0, 1),
            direction: BeamDirection.right,
            color: CrystalColor.cyan,
          ),
        ],
        elements: [
          CrystalElement(
            type: CrystalElementType.mirror,
            point: CrystalPoint(0, 2),
            initialRotation: 1,
          ),
          CrystalElement(
            type: CrystalElementType.mirror,
            point: CrystalPoint(2, 2),
            initialRotation: 0,
          ),
          CrystalElement(
            type: CrystalElementType.mirror,
            point: CrystalPoint(2, 0),
            initialRotation: 1,
          ),
          CrystalElement(
            type: CrystalElementType.mirror,
            point: CrystalPoint(0, 0),
            initialRotation: 0,
          ),
        ],
      );
      final loopResult = CrystalLightEngine.trace(loop, const {});
      expect(loopResult.beams.length, lessThan(10));
    });
  });
}
