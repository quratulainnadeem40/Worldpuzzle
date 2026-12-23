import 'dart:math';

import 'models.dart';
import 'solver.dart';

const List<Point<int>> _s1 = [Point(0, 0)];
const List<Point<int>> _h2 = [Point(0, 0), Point(0, 1)];
const List<Point<int>> _v2 = [Point(0, 0), Point(1, 0)];
const List<Point<int>> _h3 = [Point(0, 0), Point(0, 1), Point(0, 2)];
const List<Point<int>> _v3 = [Point(0, 0), Point(1, 0), Point(2, 0)];
const List<Point<int>> _sq = [
  Point(0, 0),
  Point(0, 1),
  Point(1, 0),
  Point(1, 1),
];
const List<Point<int>> _lTL = [Point(0, 0), Point(0, 1), Point(1, 0)];
const List<Point<int>> _lTR = [Point(0, 0), Point(0, 1), Point(1, 1)];
const List<Point<int>> _lBL = [Point(0, 0), Point(1, 0), Point(1, 1)];
const List<Point<int>> _lBR = [Point(0, 1), Point(1, 0), Point(1, 1)];

/// Catalog of handcrafted levels 1..15 plus verified procedural levels 16+.
class JamLevels {
  JamLevels._();

  static const int handcraftedCount = 15;

  static final List<JamLevel> handcrafted = [
    // Level 1: Warmup - Slide & Unblock
    const JamLevel(
      number: 1,
      title: 'First Unjam',
      subtitle: 'Slide blocks to matching colored gates',
      rows: 4,
      cols: 4,
      timeLimitSeconds: 60,
      gates: [
        GateSpec(side: EdgeSide.top, start: 1, length: 2, color: BlockColor.red),
        GateSpec(side: EdgeSide.right, start: 1, length: 2, color: BlockColor.blue),
        GateSpec(side: EdgeSide.bottom, start: 0, length: 2, color: BlockColor.green),
      ],
      blocks: [
        BlockPiece(id: 'b1', color: BlockColor.blue, cells: _v2, row: 0, col: 1),
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _h2, row: 2, col: 1),
        BlockPiece(id: 'g1', color: BlockColor.green, cells: _s1, row: 1, col: 0),
      ],
    ),

    // Level 2: Corner Swap
    const JamLevel(
      number: 2,
      title: 'Side Step',
      subtitle: 'Make room before heading to the gate',
      rows: 4,
      cols: 4,
      timeLimitSeconds: 65,
      gates: [
        GateSpec(side: EdgeSide.top, start: 0, length: 2, color: BlockColor.green),
        GateSpec(side: EdgeSide.left, start: 1, length: 2, color: BlockColor.yellow),
        GateSpec(side: EdgeSide.bottom, start: 2, length: 2, color: BlockColor.red),
      ],
      blocks: [
        BlockPiece(id: 'y1', color: BlockColor.yellow, cells: _v2, row: 0, col: 0),
        BlockPiece(id: 'g1', color: BlockColor.green, cells: _h2, row: 2, col: 0),
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _v2, row: 0, col: 3),
        BlockPiece(id: 'y2', color: BlockColor.yellow, cells: _s1, row: 3, col: 0),
      ],
    ),

    // Level 3: First L-Shape
    const JamLevel(
      number: 3,
      title: 'Elbow Room',
      subtitle: 'Guide L-shaped blocks around pillars',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 75,
      fixedObstacles: [Point(2, 2)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 0, length: 2, color: BlockColor.purple),
        GateSpec(side: EdgeSide.right, start: 1, length: 2, color: BlockColor.blue),
        GateSpec(side: EdgeSide.bottom, start: 3, length: 2, color: BlockColor.red),
      ],
      blocks: [
        BlockPiece(id: 'p1', color: BlockColor.purple, cells: _lBL, row: 2, col: 0),
        BlockPiece(id: 'b1', color: BlockColor.blue, cells: _h2, row: 0, col: 0),
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _v2, row: 1, col: 4),
        BlockPiece(id: 'p2', color: BlockColor.purple, cells: _s1, row: 4, col: 0),
      ],
    ),

    // Level 4: Crossroads
    const JamLevel(
      number: 4,
      title: 'Crossroads',
      subtitle: 'Clear the center lane step by step',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 80,
      fixedObstacles: [Point(0, 0), Point(4, 4)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 2, length: 2, color: BlockColor.cyan),
        GateSpec(side: EdgeSide.right, start: 2, length: 2, color: BlockColor.green),
        GateSpec(side: EdgeSide.left, start: 1, length: 2, color: BlockColor.yellow),
        GateSpec(side: EdgeSide.bottom, start: 1, length: 2, color: BlockColor.red),
      ],
      blocks: [
        BlockPiece(id: 'c1', color: BlockColor.cyan, cells: _sq, row: 2, col: 2),
        BlockPiece(id: 'y1', color: BlockColor.yellow, cells: _v2, row: 1, col: 1),
        BlockPiece(id: 'g1', color: BlockColor.green, cells: _h2, row: 0, col: 2),
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _h2, row: 4, col: 1),
        BlockPiece(id: 'g2', color: BlockColor.green, cells: _s1, row: 1, col: 4),
      ],
    ),

    // Level 5: Twin Squares
    const JamLevel(
      number: 5,
      title: 'Twin Crates',
      subtitle: 'Two 2x2 blocks competing for one corridor',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 85,
      fixedObstacles: [Point(2, 0), Point(2, 4)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 1, length: 3, color: BlockColor.red),
        GateSpec(side: EdgeSide.bottom, start: 1, length: 3, color: BlockColor.blue),
        GateSpec(side: EdgeSide.left, start: 0, length: 2, color: BlockColor.yellow),
      ],
      blocks: [
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _sq, row: 3, col: 1),
        BlockPiece(id: 'b1', color: BlockColor.blue, cells: _sq, row: 0, col: 2),
        BlockPiece(id: 'y1', color: BlockColor.yellow, cells: _v2, row: 0, col: 1),
        BlockPiece(id: 'r2', color: BlockColor.red, cells: _s1, row: 4, col: 4),
      ],
    ),

    // Level 6: Arrow Rails Intro
    const JamLevel(
      number: 6,
      title: 'Track Rails',
      subtitle: 'Arrow blocks slide only along their arrows',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 85,
      gates: [
        GateSpec(side: EdgeSide.left, start: 1, length: 2, color: BlockColor.red),
        GateSpec(side: EdgeSide.right, start: 2, length: 2, color: BlockColor.blue),
        GateSpec(side: EdgeSide.top, start: 2, length: 2, color: BlockColor.green),
        GateSpec(side: EdgeSide.bottom, start: 1, length: 2, color: BlockColor.purple),
      ],
      blocks: [
        BlockPiece(
          id: 'b1',
          color: BlockColor.blue,
          cells: _h2,
          row: 2,
          col: 0,
          axisLock: AxisLock.horizontal,
        ),
        BlockPiece(
          id: 'g1',
          color: BlockColor.green,
          cells: _v2,
          row: 3,
          col: 2,
          axisLock: AxisLock.vertical,
        ),
        BlockPiece(
          id: 'p1',
          color: BlockColor.purple,
          cells: _v2,
          row: 0,
          col: 1,
          axisLock: AxisLock.vertical,
        ),
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _lTR, row: 0, col: 3),
      ],
    ),

    // Level 7: Rail Lock Grid
    const JamLevel(
      number: 7,
      title: 'One-Way Traffic',
      subtitle: 'Slide rails out of the way to free the corner',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 90,
      fixedObstacles: [Point(0, 4), Point(4, 0)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 1, length: 2, color: BlockColor.cyan),
        GateSpec(side: EdgeSide.right, start: 1, length: 2, color: BlockColor.yellow),
        GateSpec(side: EdgeSide.bottom, start: 2, length: 2, color: BlockColor.red),
        GateSpec(side: EdgeSide.left, start: 2, length: 2, color: BlockColor.green),
      ],
      blocks: [
        BlockPiece(
          id: 'y1',
          color: BlockColor.yellow,
          cells: _h3,
          row: 2,
          col: 0,
          axisLock: AxisLock.horizontal,
        ),
        BlockPiece(
          id: 'c1',
          color: BlockColor.cyan,
          cells: _v2,
          row: 3,
          col: 2,
          axisLock: AxisLock.vertical,
        ),
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _lTL, row: 0, col: 1),
        BlockPiece(id: 'g1', color: BlockColor.green, cells: _h2, row: 3, col: 3),
        BlockPiece(id: 'c2', color: BlockColor.cyan, cells: _s1, row: 0, col: 3),
      ],
    ),

    // Level 8: Narrow Gauge
    const JamLevel(
      number: 8,
      title: 'Narrow Gauge',
      subtitle: 'Thread 3-long bars through tight gaps',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 95,
      fixedObstacles: [Point(2, 3)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 0, length: 3, color: BlockColor.purple),
        GateSpec(side: EdgeSide.right, start: 0, length: 3, color: BlockColor.red),
        GateSpec(side: EdgeSide.bottom, start: 2, length: 3, color: BlockColor.blue),
        GateSpec(side: EdgeSide.left, start: 2, length: 3, color: BlockColor.green),
      ],
      blocks: [
        BlockPiece(
          id: 'p1',
          color: BlockColor.purple,
          cells: _h3,
          row: 4,
          col: 0,
        ),
        BlockPiece(
          id: 'r1',
          color: BlockColor.red,
          cells: _h3,
          row: 1,
          col: 0,
          axisLock: AxisLock.horizontal,
        ),
        BlockPiece(
          id: 'b1',
          color: BlockColor.blue,
          cells: _v3,
          row: 0,
          col: 4,
          axisLock: AxisLock.vertical,
        ),
        BlockPiece(id: 'g1', color: BlockColor.green, cells: _sq, row: 2, col: 0),
        BlockPiece(id: 'p2', color: BlockColor.purple, cells: _s1, row: 0, col: 0),
      ],
    ),

    // Level 9: Ice Breaker Intro
    const JamLevel(
      number: 9,
      title: 'Deep Freeze',
      subtitle: 'Clear other blocks to shatter frozen ice',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 95,
      gates: [
        GateSpec(side: EdgeSide.top, start: 1, length: 2, color: BlockColor.cyan),
        GateSpec(side: EdgeSide.right, start: 1, length: 2, color: BlockColor.red),
        GateSpec(side: EdgeSide.bottom, start: 1, length: 2, color: BlockColor.yellow),
        GateSpec(side: EdgeSide.left, start: 2, length: 2, color: BlockColor.blue),
      ],
      blocks: [
        BlockPiece(
          id: 'c1',
          color: BlockColor.cyan,
          cells: _sq,
          row: 1,
          col: 1,
          freezeRemaining: 2,
        ),
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _v2, row: 1, col: 4),
        BlockPiece(id: 'y1', color: BlockColor.yellow, cells: _h2, row: 4, col: 1),
        BlockPiece(id: 'b1', color: BlockColor.blue, cells: _v2, row: 0, col: 0),
      ],
    ),

    // Level 10: Glacial Vault
    const JamLevel(
      number: 10,
      title: 'Glacial Vault',
      subtitle: 'Thaw two frozen blocks in order',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 100,
      fixedObstacles: [Point(0, 4), Point(4, 0)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 1, length: 2, color: BlockColor.green),
        GateSpec(side: EdgeSide.right, start: 2, length: 2, color: BlockColor.purple),
        GateSpec(side: EdgeSide.bottom, start: 2, length: 2, color: BlockColor.red),
        GateSpec(side: EdgeSide.left, start: 0, length: 2, color: BlockColor.blue),
      ],
      blocks: [
        BlockPiece(
          id: 'p1',
          color: BlockColor.purple,
          cells: _lBR,
          row: 2,
          col: 2,
          freezeRemaining: 2,
        ),
        BlockPiece(
          id: 'r1',
          color: BlockColor.red,
          cells: _h2,
          row: 1,
          col: 2,
          freezeRemaining: 1,
        ),
        BlockPiece(id: 'g1', color: BlockColor.green, cells: _v2, row: 2, col: 1),
        BlockPiece(id: 'b1', color: BlockColor.blue, cells: _h2, row: 0, col: 1),
        BlockPiece(id: 'g2', color: BlockColor.green, cells: _s1, row: 4, col: 4),
      ],
    ),

    // Level 11: Frozen Corridors
    const JamLevel(
      number: 11,
      title: 'Frozen Rails',
      subtitle: 'Combine directional rails with ice thawing',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 105,
      fixedObstacles: [Point(2, 2)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 2, length: 2, color: BlockColor.yellow),
        GateSpec(side: EdgeSide.right, start: 1, length: 2, color: BlockColor.cyan),
        GateSpec(side: EdgeSide.bottom, start: 0, length: 2, color: BlockColor.red),
        GateSpec(side: EdgeSide.left, start: 1, length: 2, color: BlockColor.purple),
      ],
      blocks: [
        BlockPiece(
          id: 'y1',
          color: BlockColor.yellow,
          cells: _v2,
          row: 2,
          col: 3,
          axisLock: AxisLock.vertical,
          freezeRemaining: 2,
        ),
        BlockPiece(
          id: 'c1',
          color: BlockColor.cyan,
          cells: _h2,
          row: 1,
          col: 1,
          axisLock: AxisLock.horizontal,
        ),
        BlockPiece(id: 'p1', color: BlockColor.purple, cells: _v2, row: 1, col: 0),
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _h2, row: 4, col: 1),
        BlockPiece(id: 'c2', color: BlockColor.cyan, cells: _s1, row: 3, col: 4),
      ],
    ),

    // Level 12: Dual Layer Intro
    const JamLevel(
      number: 12,
      title: 'Double Coat',
      subtitle: 'Exit once to peel the outer layer off',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 105,
      gates: [
        GateSpec(side: EdgeSide.top, start: 1, length: 2, color: BlockColor.red),
        GateSpec(side: EdgeSide.bottom, start: 1, length: 2, color: BlockColor.blue),
        GateSpec(side: EdgeSide.right, start: 1, length: 2, color: BlockColor.green),
        GateSpec(side: EdgeSide.left, start: 1, length: 2, color: BlockColor.yellow),
      ],
      blocks: [
        BlockPiece(
          id: 'rb1',
          color: BlockColor.red,
          innerColor: BlockColor.blue,
          cells: _h2,
          row: 1,
          col: 1,
        ),
        BlockPiece(id: 'g1', color: BlockColor.green, cells: _v2, row: 1, col: 4),
        BlockPiece(id: 'y1', color: BlockColor.yellow, cells: _v2, row: 2, col: 0),
        BlockPiece(id: 'g2', color: BlockColor.green, cells: _s1, row: 4, col: 3),
      ],
    ),

    // Level 13: Layer Cake
    const JamLevel(
      number: 13,
      title: 'Color Peel',
      subtitle: 'Peel outer shells to unlock matching inner paths',
      rows: 5,
      cols: 5,
      timeLimitSeconds: 110,
      fixedObstacles: [Point(0, 0), Point(4, 4)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 1, length: 2, color: BlockColor.purple),
        GateSpec(side: EdgeSide.right, start: 1, length: 2, color: BlockColor.yellow),
        GateSpec(side: EdgeSide.bottom, start: 1, length: 2, color: BlockColor.cyan),
        GateSpec(side: EdgeSide.left, start: 1, length: 2, color: BlockColor.red),
      ],
      blocks: [
        BlockPiece(
          id: 'py1',
          color: BlockColor.purple,
          innerColor: BlockColor.yellow,
          cells: _sq,
          row: 1,
          col: 1,
        ),
        BlockPiece(
          id: 'cr1',
          color: BlockColor.cyan,
          innerColor: BlockColor.red,
          cells: _h2,
          row: 3,
          col: 2,
          freezeRemaining: 1,
        ),
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _v2, row: 1, col: 0),
        BlockPiece(id: 'p1', color: BlockColor.purple, cells: _h2, row: 0, col: 2),
      ],
    ),

    // Level 14: 6x6 Metro Grid
    const JamLevel(
      number: 14,
      title: 'Metro Jam',
      subtitle: 'Navigate a busy 6x6 intersection',
      rows: 6,
      cols: 6,
      timeLimitSeconds: 120,
      fixedObstacles: [Point(2, 2), Point(3, 3)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 0, length: 3, color: BlockColor.red),
        GateSpec(side: EdgeSide.right, start: 1, length: 3, color: BlockColor.blue),
        GateSpec(side: EdgeSide.bottom, start: 2, length: 3, color: BlockColor.green),
        GateSpec(side: EdgeSide.left, start: 1, length: 3, color: BlockColor.yellow),
      ],
      blocks: [
        BlockPiece(id: 'r1', color: BlockColor.red, cells: _lTL, row: 4, col: 1),
        BlockPiece(
          id: 'b1',
          color: BlockColor.blue,
          cells: _h3,
          row: 1,
          col: 1,
          axisLock: AxisLock.horizontal,
        ),
        BlockPiece(
          id: 'g1',
          color: BlockColor.green,
          cells: _sq,
          row: 3,
          col: 4,
          freezeRemaining: 2,
        ),
        BlockPiece(
          id: 'yr1',
          color: BlockColor.yellow,
          innerColor: BlockColor.red,
          cells: _v2,
          row: 3,
          col: 0,
        ),
        BlockPiece(id: 'b2', color: BlockColor.blue, cells: _s1, row: 5, col: 3),
      ],
    ),

    // Level 15: Grand Finale
    const JamLevel(
      number: 15,
      title: 'Master Blockade',
      subtitle: 'Every mechanic combined on a 6x6 vault',
      rows: 6,
      cols: 6,
      timeLimitSeconds: 135,
      fixedObstacles: [Point(0, 0), Point(0, 5), Point(5, 0), Point(5, 5)],
      gates: [
        GateSpec(side: EdgeSide.top, start: 2, length: 2, color: BlockColor.cyan),
        GateSpec(side: EdgeSide.right, start: 2, length: 2, color: BlockColor.purple),
        GateSpec(side: EdgeSide.bottom, start: 2, length: 2, color: BlockColor.yellow),
        GateSpec(side: EdgeSide.left, start: 2, length: 2, color: BlockColor.red),
      ],
      blocks: [
        BlockPiece(
          id: 'cp1',
          color: BlockColor.cyan,
          innerColor: BlockColor.purple,
          cells: _sq,
          row: 2,
          col: 2,
          freezeRemaining: 2,
        ),
        BlockPiece(
          id: 'r1',
          color: BlockColor.red,
          cells: _h2,
          row: 2,
          col: 0,
          axisLock: AxisLock.horizontal,
        ),
        BlockPiece(
          id: 'p1',
          color: BlockColor.purple,
          cells: _v2,
          row: 1,
          col: 4,
        ),
        BlockPiece(id: 'y1', color: BlockColor.yellow, cells: _h2, row: 4, col: 2),
        BlockPiece(id: 'c1', color: BlockColor.cyan, cells: _v2, row: 0, col: 2),
        BlockPiece(id: 'r2', color: BlockColor.red, cells: _s1, row: 4, col: 1),
      ],
    ),
  ];

  /// Returns handcrafted levels 1..15 or a solver-verified procedural level 16+.
  static JamLevel forNumber(int number) {
    if (number >= 1 && number <= handcrafted.length) {
      return handcrafted[number - 1];
    }

    for (var attempt = 0; attempt < 25; attempt++) {
      final candidate = _generateProcedural(number, attempt);
      if (JamSolver.isSolvable(candidate.initialBoard(), maxStates: 6000)) {
        return candidate;
      }
    }

    // Guaranteed solvable fallback rotated from curated levels.
    final fallback = handcrafted[(number - 1) % handcrafted.length];
    return JamLevel(
      number: number,
      title: 'Endless Jam #$number',
      subtitle: fallback.subtitle,
      rows: fallback.rows,
      cols: fallback.cols,
      timeLimitSeconds: max(65, fallback.timeLimitSeconds - 5),
      fixedObstacles: fallback.fixedObstacles,
      gates: fallback.gates,
      blocks: fallback.blocks,
      isProcedural: true,
    );
  }

  static JamLevel _generateProcedural(int number, int attempt) {
    final rng = Random(number * 7919 + attempt * 131);
    final useSix = number >= 20 || number.isEven;
    final size = useSix ? 6 : 5;
    final palette = List<BlockColor>.from(BlockColor.values)..shuffle(rng);
    final cTop = palette[0];
    final cRight = palette[1];
    final cBottom = palette[2];
    final cLeft = palette[3];

    final gates = [
      GateSpec(side: EdgeSide.top, start: 1, length: size - 2, color: cTop),
      GateSpec(side: EdgeSide.right, start: 1, length: size - 2, color: cRight),
      GateSpec(side: EdgeSide.bottom, start: 1, length: size - 2, color: cBottom),
      GateSpec(side: EdgeSide.left, start: 1, length: size - 2, color: cLeft),
    ];

    final obstacles = <Point<int>>{
      if (rng.nextBool()) const Point(0, 0),
      if (rng.nextBool()) Point(size - 1, size - 1),
    };

    final shapes = [_s1, _h2, _v2, _lTL, _lBR, _sq];
    final colors = [cTop, cRight, cBottom, cLeft];
    final occupied = <Point<int>>{...obstacles};
    final blocks = <BlockPiece>[];
    final targetCount = useSix ? 6 : 5;

    for (var i = 0; i < 40 && blocks.length < targetCount; i++) {
      final shape = shapes[rng.nextInt(shapes.length)];
      final color = colors[blocks.length % colors.length];
      final row = rng.nextInt(size);
      final col = rng.nextInt(size);
      final cells = [for (final p in shape) Point<int>(row + p.x, col + p.y)];
      final valid = cells.every(
        (p) =>
            p.x >= 0 &&
            p.x < size &&
            p.y >= 0 &&
            p.y < size &&
            !occupied.contains(p),
      );
      if (!valid) continue;
      occupied.addAll(cells);
      final canFreeze = blocks.isEmpty && number >= 18;
      final useInner = blocks.length == 1 && number >= 17;
      blocks.add(
        BlockPiece(
          id: 'p${blocks.length}',
          color: color,
          innerColor: useInner ? colors[(blocks.length + 1) % colors.length] : null,
          cells: shape,
          row: row,
          col: col,
          freezeRemaining: canFreeze ? 1 : 0,
        ),
      );
    }

    return JamLevel(
      number: number,
      title: 'Endless Jam #$number',
      subtitle: 'Procedural Color Block challenge',
      rows: size,
      cols: size,
      timeLimitSeconds: 95 + (size - 5) * 20,
      fixedObstacles: obstacles.toList(),
      gates: gates,
      blocks: blocks,
      isProcedural: true,
    );
  }
}
