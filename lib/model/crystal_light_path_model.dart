import 'dart:collection';
import 'dart:math' as math;

enum CrystalElementType {
  mirror,
  prism,
  portal,
  filter,
  target,
  obstacle,
}

enum CrystalColor {
  cyan,
  violet,
  pink,
  gold,
  green,
}

enum BeamDirection { up, right, down, left }

extension BeamDirectionGeometry on BeamDirection {
  int get rowDelta {
    switch (this) {
      case BeamDirection.up:
        return -1;
      case BeamDirection.down:
        return 1;
      default:
        return 0;
    }
  }

  int get columnDelta {
    switch (this) {
      case BeamDirection.left:
        return -1;
      case BeamDirection.right:
        return 1;
      default:
        return 0;
    }
  }

  BeamDirection get opposite => BeamDirection.values[(index + 2) % 4];

  BeamDirection get turnClockwise => BeamDirection.values[(index + 1) % 4];

  BeamDirection get turnCounterClockwise =>
      BeamDirection.values[(index + 3) % 4];
}

class CrystalPoint {
  final int row;
  final int column;

  const CrystalPoint(this.row, this.column);

  String get key => '$row:$column';

  CrystalPoint move(BeamDirection direction) => CrystalPoint(
        row + direction.rowDelta,
        column + direction.columnDelta,
      );

  @override
  bool operator ==(Object other) =>
      other is CrystalPoint && other.row == row && other.column == column;

  @override
  int get hashCode => Object.hash(row, column);
}

class CrystalEmitter {
  final CrystalPoint point;
  final BeamDirection direction;
  final CrystalColor color;

  const CrystalEmitter({
    required this.point,
    required this.direction,
    required this.color,
  });
}

class CrystalElement {
  final CrystalElementType type;
  final CrystalPoint point;
  final int initialRotation;
  final int solutionRotation;
  final CrystalColor color;
  final CrystalColor secondaryColor;
  final String? portalId;

  const CrystalElement({
    required this.type,
    required this.point,
    this.initialRotation = 0,
    this.solutionRotation = 0,
    this.color = CrystalColor.cyan,
    this.secondaryColor = CrystalColor.pink,
    this.portalId,
  });

  bool get isRotatable =>
      type == CrystalElementType.mirror || type == CrystalElementType.prism;
}

class CrystalLevel {
  final int number;
  final String name;
  final String difficulty;
  final String instruction;
  final int rows;
  final int columns;
  final List<CrystalEmitter> emitters;
  final List<CrystalElement> elements;

  const CrystalLevel({
    required this.number,
    required this.name,
    required this.difficulty,
    required this.instruction,
    required this.rows,
    required this.columns,
    required this.emitters,
    required this.elements,
  });
}

class CrystalBeam {
  final CrystalPoint point;
  final BeamDirection incoming;
  final BeamDirection outgoing;
  final CrystalColor color;

  const CrystalBeam({
    required this.point,
    required this.incoming,
    required this.outgoing,
    required this.color,
  });
}

class CrystalSimulation {
  final List<CrystalBeam> beams;
  final Set<String> activatedTargets;
  final Set<String> wrongTargets;
  final Set<String> visitedCells;

  const CrystalSimulation({
    required this.beams,
    required this.activatedTargets,
    required this.wrongTargets,
    required this.visitedCells,
  });
}

class CrystalLightEngine {
  static const int maxSteps = 1200;

  static CrystalSimulation trace(
    CrystalLevel level,
    Map<String, int> rotations,
  ) {
    final elements = <String, CrystalElement>{
      for (final element in level.elements) element.point.key: element,
    };
    final queue = Queue<_Ray>();
    for (final emitter in level.emitters) {
      queue.add(_Ray(
        point: emitter.point.move(emitter.direction),
        direction: emitter.direction,
        color: emitter.color,
      ));
    }

    final visitedStates = <String>{};
    final beams = <CrystalBeam>[];
    final activated = <String>{};
    final wrong = <String>{};
    final visitedCells = <String>{};
    var steps = 0;

    while (queue.isNotEmpty && steps < maxSteps) {
      final ray = queue.removeFirst();
      var point = ray.point;
      var direction = ray.direction;
      var color = ray.color;

      while (_inside(point, level)) {
        steps++;
        if (steps >= maxSteps) break;

        final stateKey = '${point.key}|${direction.index}|${color.index}';
        if (!visitedStates.add(stateKey)) break;

        visitedCells.add(point.key);
        final element = elements[point.key];

        if (element == null) {
          beams.add(CrystalBeam(
            point: point,
            incoming: direction,
            outgoing: direction,
            color: color,
          ));
          point = point.move(direction);
          continue;
        }

        switch (element.type) {
          case CrystalElementType.obstacle:
            break;
          case CrystalElementType.target:
            beams.add(CrystalBeam(
              point: point,
              incoming: direction,
              outgoing: direction,
              color: color,
            ));
            if (color == element.color) {
              activated.add(point.key);
            } else {
              wrong.add(point.key);
            }
            point = point.move(direction);
            continue;
          case CrystalElementType.filter:
            beams.add(CrystalBeam(
              point: point,
              incoming: direction,
              outgoing: direction,
              color: color,
            ));
            color = element.color;
            point = point.move(direction);
            continue;
          case CrystalElementType.portal:
            beams.add(CrystalBeam(
              point: point,
              incoming: direction,
              outgoing: direction,
              color: color,
            ));
            final pair = level.elements.where((candidate) =>
                candidate.type == CrystalElementType.portal &&
                candidate.portalId == element.portalId &&
                candidate.point != element.point);
            if (pair.isEmpty) break;
            final exit = pair.first;
            visitedCells.add(exit.point.key);
            point = exit.point.move(direction);
            continue;
          case CrystalElementType.mirror:
            final rotation =
                (rotations[element.point.key] ?? element.initialRotation) % 2;
            final outgoing = _reflect(direction, rotation);
            beams.add(CrystalBeam(
              point: point,
              incoming: direction,
              outgoing: outgoing,
              color: color,
            ));
            direction = outgoing;
            point = point.move(direction);
            continue;
          case CrystalElementType.prism:
            final rotation =
                (rotations[element.point.key] ?? element.initialRotation) % 2;
            final branchDirection = rotation == 0
                ? direction.turnClockwise
                : direction.turnCounterClockwise;
            beams.add(CrystalBeam(
              point: point,
              incoming: direction,
              outgoing: direction,
              color: color,
            ));
            queue.add(_Ray(
              point: point.move(branchDirection),
              direction: branchDirection,
              color: element.secondaryColor,
            ));
            point = point.move(direction);
            continue;
        }
        break;
      }
    }

    wrong.removeAll(activated);
    return CrystalSimulation(
      beams: List.unmodifiable(beams),
      activatedTargets: Set.unmodifiable(activated),
      wrongTargets: Set.unmodifiable(wrong),
      visitedCells: Set.unmodifiable(visitedCells),
    );
  }

  static BeamDirection _reflect(BeamDirection incoming, int rotation) {
    // Rotation 0 is '/', rotation 1 is '\\'.
    const slash = [
      BeamDirection.right,
      BeamDirection.up,
      BeamDirection.left,
      BeamDirection.down,
    ];
    const backslash = [
      BeamDirection.left,
      BeamDirection.down,
      BeamDirection.right,
      BeamDirection.up,
    ];
    return rotation == 0 ? slash[incoming.index] : backslash[incoming.index];
  }

  static bool _inside(CrystalPoint point, CrystalLevel level) =>
      point.row >= 0 &&
      point.row < level.rows &&
      point.column >= 0 &&
      point.column < level.columns;

  static bool isSolvedConfiguration(CrystalLevel level) {
    final solution = <String, int>{
      for (final element in level.elements)
        if (element.isRotatable) element.point.key: element.solutionRotation,
    };
    final result = trace(level, solution);
    final targets = level.elements
        .where((element) => element.type == CrystalElementType.target)
        .map((element) => element.point.key)
        .toSet();
    return result.activatedTargets.containsAll(targets) &&
        result.wrongTargets.isEmpty;
  }
}

CrystalLevel crystalLevelForStage(int stage) {
  if (stage < 1) {
    throw ArgumentError.value(stage, 'stage', 'Must be a positive level.');
  }
  if (stage <= crystalLevels.length) return crystalLevels[stage - 1];

  final tier = (stage - crystalLevels.length - 1) ~/ 12;
  final size = math.min(12, 7 + tier);
  final sourceRow = size - 2;
  final targetRow = 1 + stage % (sourceRow - 1);
  final mirrorColumn = 1 + (stage * 7) % (size - 2);
  final pathCells = <String>{};

  for (var column = 1; column <= mirrorColumn; column++) {
    pathCells.add(CrystalPoint(sourceRow, column).key);
  }
  for (var row = targetRow; row < sourceRow; row++) {
    pathCells.add(CrystalPoint(row, mirrorColumn).key);
  }
  for (var column = mirrorColumn + 1; column < size; column++) {
    pathCells.add(CrystalPoint(targetRow, column).key);
  }

  final availableCells = <CrystalPoint>[
    for (var row = 0; row < size; row++)
      for (var column = 0; column < size; column++)
        if (!pathCells.contains(CrystalPoint(row, column).key) &&
            !(row == sourceRow && column == 0))
          CrystalPoint(row, column),
  ]..shuffle(math.Random(stage * 104729 + 31));
  final obstacleCount = math.min(7, 2 + (stage - 9) ~/ 18);
  final decoyCount = math.min(4, 1 + (stage - 9) ~/ 30);
  final color = CrystalColor.values[stage % CrystalColor.values.length];
  final firstInitialRotation = stage.isEven ? 0 : 1;
  final secondInitialRotation = stage.isEven ? 1 : 0;
  final elements = <CrystalElement>[
    CrystalElement(
      type: CrystalElementType.mirror,
      point: CrystalPoint(sourceRow, mirrorColumn),
      initialRotation: firstInitialRotation,
      solutionRotation: 0,
    ),
    CrystalElement(
      type: CrystalElementType.mirror,
      point: CrystalPoint(targetRow, mirrorColumn),
      initialRotation: secondInitialRotation,
      solutionRotation: 0,
    ),
    CrystalElement(
      type: CrystalElementType.target,
      point: CrystalPoint(targetRow, size - 1),
      color: color,
    ),
  ];

  for (var index = 0; index < obstacleCount + decoyCount; index++) {
    final point = availableCells[index];
    if (index < obstacleCount) {
      elements.add(CrystalElement(
        type: CrystalElementType.obstacle,
        point: point,
        color: color,
      ));
    } else {
      final rotation = (stage + index) % 2;
      elements.add(CrystalElement(
        type:
            index.isEven ? CrystalElementType.mirror : CrystalElementType.prism,
        point: point,
        initialRotation: rotation,
        solutionRotation: rotation,
        color: color,
        secondaryColor: CrystalColor
            .values[(stage + index + 1) % CrystalColor.values.length],
      ));
    }
  }

  return CrystalLevel(
    number: stage,
    name: 'Crystal Resonance $stage',
    difficulty: stage <= 15
        ? 'VERY HARD'
        : stage <= 30
            ? 'EXPERT'
            : stage <= 50
                ? 'HIGHLY CHALLENGING'
                : 'CONTINUOUSLY ADVANCED',
    instruction: 'Align both mirrors to channel the beam into the receiver.',
    rows: size,
    columns: size,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(sourceRow, 0),
        direction: BeamDirection.right,
        color: color,
      ),
    ],
    elements: List.unmodifiable(elements),
  );
}

class _Ray {
  final CrystalPoint point;
  final BeamDirection direction;
  final CrystalColor color;

  const _Ray({
    required this.point,
    required this.direction,
    required this.color,
  });
}

const List<CrystalLevel> crystalLevels = [
  CrystalLevel(
    number: 1,
    name: 'Light the Crystal',
    difficulty: 'VERY EASY',
    instruction: 'Tap the mirror until the light reaches the crystal.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(5, 0),
        direction: BeamDirection.right,
        color: CrystalColor.cyan,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.mirror,
        point: CrystalPoint(5, 2),
        initialRotation: 1,
        solutionRotation: 0,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(2, 2),
        color: CrystalColor.cyan,
      ),
    ],
  ),
  CrystalLevel(
    number: 2,
    name: 'Mirror Reflection',
    difficulty: 'EASY',
    instruction: 'Rotate both mirrors to guide the beam around the corner.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(5, 0),
        direction: BeamDirection.right,
        color: CrystalColor.cyan,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.mirror,
        point: CrystalPoint(5, 2),
        initialRotation: 1,
        solutionRotation: 0,
      ),
      CrystalElement(
        type: CrystalElementType.mirror,
        point: CrystalPoint(2, 2),
        initialRotation: 0,
        solutionRotation: 1,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(2, 0),
        color: CrystalColor.cyan,
      ),
    ],
  ),
  CrystalLevel(
    number: 3,
    name: 'Rainbow Split',
    difficulty: 'EASY',
    instruction: 'The prism splits light. Send both colours to their crystals.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(3, 0),
        direction: BeamDirection.right,
        color: CrystalColor.cyan,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.prism,
        point: CrystalPoint(3, 2),
        initialRotation: 1,
        solutionRotation: 0,
        secondaryColor: CrystalColor.pink,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(3, 6),
        color: CrystalColor.cyan,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(6, 2),
        color: CrystalColor.pink,
      ),
    ],
  ),
  CrystalLevel(
    number: 4,
    name: 'Crystal Portal',
    difficulty: 'MEDIUM',
    instruction: 'Reflect the beam into a portal to reach the distant crystal.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(5, 0),
        direction: BeamDirection.right,
        color: CrystalColor.violet,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.mirror,
        point: CrystalPoint(5, 2),
        initialRotation: 1,
        solutionRotation: 0,
      ),
      CrystalElement(
        type: CrystalElementType.portal,
        point: CrystalPoint(2, 2),
        portalId: 'A',
        color: CrystalColor.violet,
      ),
      CrystalElement(
        type: CrystalElementType.portal,
        point: CrystalPoint(1, 5),
        portalId: 'A',
        color: CrystalColor.violet,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(0, 5),
        color: CrystalColor.violet,
      ),
    ],
  ),
  CrystalLevel(
    number: 5,
    name: 'Crystal Network',
    difficulty: 'MEDIUM',
    instruction: 'Light all three crystals along the connected route.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(5, 0),
        direction: BeamDirection.right,
        color: CrystalColor.green,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(5, 2),
        color: CrystalColor.green,
      ),
      CrystalElement(
        type: CrystalElementType.mirror,
        point: CrystalPoint(5, 3),
        initialRotation: 1,
        solutionRotation: 0,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(2, 3),
        color: CrystalColor.green,
      ),
      CrystalElement(
        type: CrystalElementType.mirror,
        point: CrystalPoint(1, 3),
        initialRotation: 1,
        solutionRotation: 0,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(1, 6),
        color: CrystalColor.green,
      ),
    ],
  ),
  CrystalLevel(
    number: 6,
    name: 'Crystal Maze',
    difficulty: 'MEDIUM-HARD',
    instruction:
        'Avoid dark blocks and use both mirrors to find the safe path.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(5, 0),
        direction: BeamDirection.right,
        color: CrystalColor.cyan,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.mirror,
        point: CrystalPoint(5, 1),
        initialRotation: 1,
        solutionRotation: 0,
      ),
      CrystalElement(
        type: CrystalElementType.mirror,
        point: CrystalPoint(2, 1),
        initialRotation: 1,
        solutionRotation: 0,
      ),
      CrystalElement(
        type: CrystalElementType.obstacle,
        point: CrystalPoint(5, 2),
      ),
      CrystalElement(
        type: CrystalElementType.obstacle,
        point: CrystalPoint(4, 3),
      ),
      CrystalElement(
        type: CrystalElementType.obstacle,
        point: CrystalPoint(3, 3),
      ),
      CrystalElement(
        type: CrystalElementType.obstacle,
        point: CrystalPoint(3, 4),
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(2, 6),
        color: CrystalColor.cyan,
      ),
    ],
  ),
  CrystalLevel(
    number: 7,
    name: 'Prism Master',
    difficulty: 'HARD',
    instruction:
        'Split the beam, then change the lower beam with a colour filter.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(4, 0),
        direction: BeamDirection.right,
        color: CrystalColor.cyan,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.prism,
        point: CrystalPoint(4, 2),
        initialRotation: 1,
        solutionRotation: 0,
        secondaryColor: CrystalColor.pink,
      ),
      CrystalElement(
        type: CrystalElementType.filter,
        point: CrystalPoint(5, 2),
        color: CrystalColor.violet,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(4, 6),
        color: CrystalColor.cyan,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(6, 2),
        color: CrystalColor.violet,
      ),
    ],
  ),
  CrystalLevel(
    number: 8,
    name: 'Ultimate Crystal Power',
    difficulty: 'VERY HARD',
    instruction:
        'Coordinate both emitters and the prism to awaken every crystal.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(5, 0),
        direction: BeamDirection.right,
        color: CrystalColor.cyan,
      ),
      CrystalEmitter(
        point: CrystalPoint(6, 6),
        direction: BeamDirection.left,
        color: CrystalColor.cyan,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.mirror,
        point: CrystalPoint(5, 2),
        initialRotation: 1,
        solutionRotation: 0,
      ),
      CrystalElement(
        type: CrystalElementType.prism,
        point: CrystalPoint(3, 2),
        initialRotation: 1,
        solutionRotation: 0,
        secondaryColor: CrystalColor.pink,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(0, 2),
        color: CrystalColor.cyan,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(3, 6),
        color: CrystalColor.pink,
      ),
      CrystalElement(
        type: CrystalElementType.filter,
        point: CrystalPoint(6, 5),
        color: CrystalColor.violet,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(6, 3),
        color: CrystalColor.violet,
      ),
    ],
  ),
];

const List<CrystalLevel> crystalCorePhases = [
  CrystalLevel(
    number: 8,
    name: 'Crystal Core — First Ring',
    difficulty: 'FINAL CHALLENGE · 1/3',
    instruction: 'Turn the prism to split cyan light into the first receiver.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(5, 0),
        direction: BeamDirection.right,
        color: CrystalColor.cyan,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.prism,
        point: CrystalPoint(5, 2),
        initialRotation: 1,
        solutionRotation: 0,
        secondaryColor: CrystalColor.cyan,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(6, 2),
        color: CrystalColor.cyan,
      ),
    ],
  ),
  CrystalLevel(
    number: 8,
    name: 'Crystal Core — Twin Rings',
    difficulty: 'FINAL CHALLENGE · 2/3',
    instruction: 'Align both prisms to charge the cyan and pink receivers.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(5, 0),
        direction: BeamDirection.right,
        color: CrystalColor.cyan,
      ),
      CrystalEmitter(
        point: CrystalPoint(1, 0),
        direction: BeamDirection.right,
        color: CrystalColor.pink,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.prism,
        point: CrystalPoint(5, 2),
        initialRotation: 1,
        solutionRotation: 0,
        secondaryColor: CrystalColor.cyan,
      ),
      CrystalElement(
        type: CrystalElementType.prism,
        point: CrystalPoint(1, 2),
        initialRotation: 1,
        solutionRotation: 0,
        secondaryColor: CrystalColor.pink,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(6, 2),
        color: CrystalColor.cyan,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(2, 2),
        color: CrystalColor.pink,
      ),
    ],
  ),
  CrystalLevel(
    number: 8,
    name: 'Crystal Core — Full Alignment',
    difficulty: 'FINAL CHALLENGE · 3/3',
    instruction: 'Restore the core by activating all three colored receivers.',
    rows: 7,
    columns: 7,
    emitters: [
      CrystalEmitter(
        point: CrystalPoint(5, 0),
        direction: BeamDirection.right,
        color: CrystalColor.cyan,
      ),
      CrystalEmitter(
        point: CrystalPoint(1, 0),
        direction: BeamDirection.right,
        color: CrystalColor.pink,
      ),
      CrystalEmitter(
        point: CrystalPoint(6, 6),
        direction: BeamDirection.up,
        color: CrystalColor.green,
      ),
    ],
    elements: [
      CrystalElement(
        type: CrystalElementType.prism,
        point: CrystalPoint(5, 2),
        initialRotation: 1,
        solutionRotation: 0,
        secondaryColor: CrystalColor.cyan,
      ),
      CrystalElement(
        type: CrystalElementType.prism,
        point: CrystalPoint(1, 2),
        initialRotation: 1,
        solutionRotation: 0,
        secondaryColor: CrystalColor.pink,
      ),
      CrystalElement(
        type: CrystalElementType.prism,
        point: CrystalPoint(4, 6),
        initialRotation: 0,
        solutionRotation: 1,
        secondaryColor: CrystalColor.green,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(6, 2),
        color: CrystalColor.cyan,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(2, 2),
        color: CrystalColor.pink,
      ),
      CrystalElement(
        type: CrystalElementType.target,
        point: CrystalPoint(4, 5),
        color: CrystalColor.green,
      ),
    ],
  ),
];
