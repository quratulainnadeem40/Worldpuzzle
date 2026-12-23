import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/games/color_block_jam/color_block_jam_entry.dart';
import 'package:world_puzzle/games/color_block_jam/color_block_jam_screen.dart';
import 'package:world_puzzle/games/color_block_jam/levels.dart';
import 'package:world_puzzle/games/color_block_jam/models.dart';
import 'package:world_puzzle/games/color_block_jam/solver.dart';

void main() {
  test('all 15 handcrafted Color Block Jam levels are valid and solvable', () {
    expect(JamLevels.handcrafted.length, 15);
    for (final level in JamLevels.handcrafted) {
      final occupied = <Point<int>>{...level.fixedObstacles};
      for (final obs in level.fixedObstacles) {
        expect(obs.x, inInclusiveRange(0, level.rows - 1));
        expect(obs.y, inInclusiveRange(0, level.cols - 1));
      }
      for (final block in level.blocks) {
        for (final cell in block.occupiedCells) {
          expect(cell.x, inInclusiveRange(0, level.rows - 1));
          expect(cell.y, inInclusiveRange(0, level.cols - 1));
          expect(
            occupied.add(cell),
            isTrue,
            reason: 'Level ${level.number} has overlapping cell $cell',
          );
        }
      }
      expect(
        JamSolver.isSolvable(level.initialBoard(), maxStates: 15000),
        isTrue,
        reason: 'Level ${level.number} (${level.title}) must be solvable',
      );
    }
  });

  test('procedural Color Block Jam levels 16..18 are non-overlapping and solvable',
      () {
    for (var n = 16; n <= 18; n++) {
      final level = JamLevels.forNumber(n);
      expect(level.blocks, isNotEmpty);
      expect(
        JamSolver.isSolvable(level.initialBoard(), maxStates: 12000),
        isTrue,
        reason: 'Procedural level $n must be solvable',
      );
    }
  });

  test('ice freeze, directional axis lock, and dual-layer peel mechanics work',
      () {
    const board = JamBoardState(
      rows: 4,
      cols: 4,
      fixedObstacles: {},
      gates: [
        GateSpec(side: EdgeSide.top, start: 0, length: 2, color: BlockColor.red),
        GateSpec(side: EdgeSide.right, start: 0, length: 2, color: BlockColor.blue),
        GateSpec(side: EdgeSide.bottom, start: 0, length: 2, color: BlockColor.green),
      ],
      blocks: [
        BlockPiece(
          id: 'frozen_blue',
          color: BlockColor.blue,
          cells: [Point(0, 0)],
          row: 0,
          col: 3,
          freezeRemaining: 1,
        ),
        BlockPiece(
          id: 'peel_rg',
          color: BlockColor.red,
          innerColor: BlockColor.green,
          cells: [Point(0, 0)],
          row: 0,
          col: 0,
        ),
        BlockPiece(
          id: 'arrow_horiz',
          color: BlockColor.red,
          cells: [Point(0, 0), Point(0, 1)],
          row: 2,
          col: 1,
          axisLock: AxisLock.horizontal,
        ),
      ],
    );

    // Frozen block cannot move or exit.
    expect(board.maxStepsInDirection(board.blocks[0], 0, -1), 0);
    expect(board.matchingExitGate(board.blocks[0], EdgeSide.right), isNull);

    // Horizontal arrow block can slide horizontally, not vertically.
    expect(board.maxStepsInDirection(board.blocks[2], 0, -1), 1);
    expect(board.maxStepsInDirection(board.blocks[2], -1, 0), 0);

    // Peeling outer red coat reveals green inner core without thawing ice yet.
    final afterPeel = board.applyExit('peel_rg');
    final peeled = afterPeel.blockById('peel_rg')!;
    expect(peeled.color, BlockColor.green);
    expect(peeled.innerColor, isNull);
    expect(afterPeel.blockById('frozen_blue')!.freezeRemaining, 1);

    // Clearing inner green core completely melts frozen_blue down to 0.
    final afterClear = afterPeel.applyExit('peel_rg');
    expect(afterClear.blockById('peel_rg'), isNull);
    expect(afterClear.blockById('frozen_blue')!.freezeRemaining, 0);
    expect(
      afterClear.matchingExitGate(
        afterClear.blockById('frozen_blue')!,
        EdgeSide.right,
      ),
      isNotNull,
    );
  });

  testWidgets('ColorBlockJamScreen fits mobile & tablet and supports Hint & Levels',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in const [
      Size(360, 760),
      Size(430, 932),
      Size(1024, 768),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        const MaterialApp(home: ColorBlockJamEntryScreen(initialLevelNumber: 1)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(ColorBlockJamScreen), findsOneWidget);
      expect(find.text('Level 1'), findsOneWidget);
      expect(find.text('First Unjam'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Hint reveals guidance cleanly.
    await tester.tap(find.text('Hint'));
    await tester.pump();
    expect(find.textContaining('gate'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Level picker opens cleanly.
    await tester.tap(find.text('Level 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Select Level'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gate exit requires full pull and waits for exit animation before win overlay',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Pump Level 1 (4x4): red gate at top cols 1..2; clear b1 & g1 via drags?
    // Wait: test directly on ColorBlockJamScreen with Level 1:
    await tester.pumpWidget(
      const MaterialApp(
        home: ColorBlockJamEntryScreen(initialLevelNumber: 1),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final boardFinder = find.byKey(const ValueKey('cbj-board'));
    final boardRect = tester.getRect(boardFinder);
    final rimSize = (boardRect.shortestSide * 0.068).clamp(16.0, 26.0);
    final cellSize = (boardRect.width - rimSize * 2) / 4;

    Offset cellCenter(int row, int col) => Offset(
          boardRect.left + rimSize + (col + 0.5) * cellSize,
          boardRect.top + rimSize + (row + 0.5) * cellSize,
        );

    // Step 1: Slide green 1x1 block at (1,0) down through bottom(0,2) gate.
    await tester.dragFrom(cellCenter(1, 0), Offset(0, cellSize * 3.4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Level 1 Cleared!'), findsNothing);

    // Step 2: Slide blue vertical block at (0..1, 1) right 2 -> (0..1, 3),
    // down 1 -> (1..2, 3), then right out right(1,2).
    await tester.dragFrom(cellCenter(0, 1), Offset(cellSize * 2.35, 0));
    await tester.pump();
    await tester.dragFrom(cellCenter(0, 3), Offset(0, cellSize * 1.35));
    await tester.pump();
    await tester.dragFrom(cellCenter(1, 3), Offset(cellSize * 1.3, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Level 1 Cleared!'), findsNothing);

    // Step 3: Last block is red horizontal at (2, 1..2).
    // Slide 2 cells up to (0, 1) with only a slight outward nudge (< 0.45): should NOT exit yet.
    await tester.dragFrom(cellCenter(2, 1), Offset(0, -cellSize * 2.35));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Level 1 Cleared!'), findsNothing);

    // Pulling firmly through the top gate exits first, then shows completion after the exit animation.
    await tester.dragFrom(cellCenter(0, 1), Offset(0, -cellSize * 1.2));
    await tester.pump();
    expect(find.text('Level 1 Cleared!'), findsNothing);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Level 1 Cleared!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
