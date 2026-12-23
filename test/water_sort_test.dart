import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/games/water_sort/levels.dart';
import 'package:world_puzzle/games/water_sort/models.dart';
import 'package:world_puzzle/games/water_sort/solver.dart';
import 'package:world_puzzle/games/water_sort/water_sort_entry.dart';
import 'package:world_puzzle/games/water_sort/water_sort_screen.dart';

void main() {
  test('generated Water Sort levels 1..25 are valid and solvable', () {
    for (var n = 1; n <= 25; n++) {
      final level = WaterSortLevels.forNumber(n);
      final counts = <LiquidColor, int>{};
      for (final tube in level.initialBoard.tubes) {
        for (final c in tube.colors) {
          counts[c] = (counts[c] ?? 0) + 1;
        }
      }
      expect(counts.length, level.colorCount, reason: 'Level $n color count');
      for (final entry in counts.entries) {
        expect(entry.value, TubeState.defaultCapacity,
            reason: 'Level $n color ${entry.key}');
      }
      expect(level.initialBoard.isSolved, isFalse,
          reason: 'Level $n should not start solved');
      expect(
        WaterSortSolver.isSolvable(level.initialBoard, maxStates: 10000),
        isTrue,
        reason: 'Level $n must be solvable',
      );
    }
  });

  test('pouring rules and mystery layer reveal behave accurately', () {
    const board = WaterSortBoard(
      tubes: [
        TubeState(
          colors: [LiquidColor.red, LiquidColor.blue, LiquidColor.blue],
          hiddenCount: 1,
        ),
        TubeState(
          colors: [LiquidColor.red, LiquidColor.blue],
        ),
        TubeState(colors: []),
      ],
    );

    // Tube 0 top is hiddenCount=1 (index 0 red is hidden, indices 1..2 blue visible).
    expect(board.tubes[0].isHiddenAt(0), isTrue);
    expect(board.tubes[0].topRunLength, 2);

    // Pour 2 blue units from tube 0 -> tube 1 (top is blue, space is 2).
    expect(board.canPour(0, 1), isTrue);
    final (afterPour, units) = board.pour(0, 1);
    expect(units, 2);
    expect(afterPour.tubes[1].colors, [
      LiquidColor.red,
      LiquidColor.blue,
      LiquidColor.blue,
      LiquidColor.blue,
    ]);
    // Remaining red at bottom of tube 0 is now exposed as top, so hiddenCount resets to 0.
    expect(afterPour.tubes[0].colors, [LiquidColor.red]);
    expect(afterPour.tubes[0].hiddenCount, 0);
    expect(afterPour.tubes[0].isHiddenAt(0), isFalse);

    // Pouring red onto blue fails.
    expect(afterPour.canPour(0, 1), isFalse);
  });

  testWidgets('WaterSortScreen fits mobile/tablet and supports Hint, +1 Tube & Levels',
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
        MaterialApp(
          key: ValueKey('ws_$size'),
          home: const WaterSortEntryScreen(initialLevelNumber: 1),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(WaterSortScreen), findsOneWidget);
      expect(find.text('Level 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Hint selects source bottle and shows pour guidance.
    await tester.tap(find.text('Hint'));
    await tester.pump();
    expect(find.textContaining('Pour '), findsOneWidget);
    expect(tester.takeException(), isNull);

    // +1 Tube adds an extra bottle and deducts 40 coins (200 -> 160).
    await tester.tap(find.text('+1 Tube (40)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('160'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Level picker opens cleanly.
    await tester.tap(find.text('Level 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Select Water Sort Level'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
