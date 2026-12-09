import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/crystal_slide_widget.dart';

Future<void> _pumpStage(
  WidgetTester tester, {
  required int stage,
  required VoidCallback onSolved,
  int hintTrigger = 0,
  Key? key,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CrystalSlideWidget(
            key: key ?? ValueKey('crystal-stage-$stage'),
            stage: stage,
            hintTrigger: hintTrigger,
            onSolved: onSolved,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('maze requires collecting every shard before the exit',
      (tester) async {
    var solveCount = 0;
    await _pumpStage(tester, stage: 2, onSolved: () => solveCount++);

    const route = [0, 1, 8, 15, 16, 17, 24, 31, 32, 33, 34, 41, 48];
    for (var index = 1; index < route.length; index++) {
      final difference = route[index] - route[index - 1];
      final control = switch (difference) {
        1 => 'crystal-maze-right',
        -1 => 'crystal-maze-left',
        7 => 'crystal-maze-down',
        -7 => 'crystal-maze-up',
        _ => throw StateError('Maze route contains non-adjacent cells.'),
      };
      await tester.tap(find.byKey(ValueKey(control)));
      await tester.pump();
    }

    expect(solveCount, 1);
    expect(find.textContaining('SHARDS 3/3'), findsOneWidget);
  });

  testWidgets('sliding puzzle follows its deterministic solution',
      (tester) async {
    var solveCount = 0;
    await _pumpStage(tester, stage: 3, onSolved: () => solveCount++);

    await tester.tap(find.byKey(const ValueKey('crystal-slide-tile-7')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('crystal-slide-tile-8')));
    await tester.pump();

    expect(solveCount, 1);
  });

  testWidgets('memory puzzle pairs each crystal face and completes once',
      (tester) async {
    var solveCount = 0;
    await _pumpStage(tester, stage: 4, onSolved: () => solveCount++);

    for (final pair in const [
      [0, 4],
      [1, 5],
      [2, 6],
      [3, 7],
    ]) {
      for (final card in pair) {
        await tester.tap(
          find.byKey(ValueKey('crystal-memory-card-$card')),
        );
        await tester.pump();
      }
    }

    expect(solveCount, 1);
  });

  testWidgets('match-three hints guide valid swaps until the core is charged',
      (tester) async {
    var solveCount = 0;
    var hintTrigger = 0;

    Future<void> rebuild() async {
      await _pumpStage(
        tester,
        stage: 5,
        hintTrigger: hintTrigger,
        key: const ValueKey('match-three-puzzle'),
        onSolved: () => solveCount++,
      );
    }

    await rebuild();
    for (var turn = 0; turn < 5 && solveCount == 0; turn++) {
      hintTrigger++;
      await rebuild();
      final hinted = <int>[
        for (var index = 0; index < 25; index++)
          if (find
              .byKey(ValueKey('crystal-match-hint-$index'))
              .evaluate()
              .isNotEmpty)
            index,
      ];
      expect(hinted, hasLength(2));

      await tester.tap(
        find.byKey(ValueKey('crystal-match-hint-${hinted.first}')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(ValueKey('crystal-match-cell-${hinted.last}')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
    }

    expect(solveCount, 1);
  });

  testWidgets('energy board accepts all three non-overlapping routes',
      (tester) async {
    var solveCount = 0;
    await _pumpStage(tester, stage: 6, onSolved: () => solveCount++);

    final board =
        tester.getRect(find.byKey(const ValueKey('crystal-energy-board')));
    Offset centerOfCell(int cell) => Offset(
          board.left + (cell % 6 + .5) * board.width / 6,
          board.top + (cell ~/ 6 + .5) * board.height / 6,
        );

    for (final route in const [
      [24, 18, 12, 6],
      [2, 3, 4, 5],
      [23, 29, 35],
    ]) {
      final gesture = await tester.startGesture(centerOfCell(route.first));
      if (route.first == 24) {
        await gesture.moveTo(centerOfCell(12));
        await gesture.moveTo(centerOfCell(25));
        await gesture.moveTo(centerOfCell(26));
        await gesture.moveTo(centerOfCell(24));
      }
      for (final cell in route.skip(1)) {
        await gesture.moveTo(centerOfCell(cell));
      }
      await gesture.up();
      await tester.pump();
    }

    expect(solveCount, 1);
  });

  testWidgets('logic chamber requires all three correct answers',
      (tester) async {
    var solveCount = 0;
    await _pumpStage(tester, stage: 7, onSolved: () => solveCount++);

    await tester.tap(find.byKey(const ValueKey('crystal-logic-answer-18')));
    await tester.pump();
    expect(solveCount, 0);

    for (final answer in [20, 48, 25]) {
      await tester.tap(
        find.byKey(ValueKey('crystal-logic-answer-$answer')),
      );
      await tester.pump();
    }

    expect(solveCount, 1);
  });

  testWidgets('Crystal Levels 6–8 hints, resets, and cancels stale completion',
      (tester) async {
    for (final stage in [6, 7, 8]) {
      var solveCount = 0;
      final activeKey = ValueKey('crystal-audit-$stage');
      await _pumpStage(
        tester,
        stage: stage,
        onSolved: () => solveCount++,
        key: activeKey,
      );
      await _pumpStage(
        tester,
        stage: stage,
        hintTrigger: 1,
        onSolved: () => solveCount++,
        key: activeKey,
      );

      if (stage == 7) {
        await tester.tap(
          find.byKey(const ValueKey('crystal-logic-answer-20')),
        );
        await tester.pump();
        expect(find.textContaining('CORRECT PATTERNS 1/3'), findsOneWidget);
      } else if (stage == 8) {
        expect(find.text('HINT: TURN THE PRISM CLOCKWISE'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('crystal-cell-5-2')));
        await tester.pump();
        expect(find.text('CRYSTAL ENERGY RESTORED!'), findsOneWidget);
      }

      await _pumpStage(
        tester,
        stage: stage,
        hintTrigger: 1,
        onSolved: () => solveCount++,
        key: ValueKey('crystal-audit-reset-$stage'),
      );
      if (stage == 6) {
        expect(find.textContaining('CONNECTED 0/3'), findsOneWidget);
      } else if (stage == 7) {
        expect(find.textContaining('CORRECT PATTERNS 0/3'), findsOneWidget);
      } else {
        expect(find.text('TAP A MIRROR OR PRISM TO ROTATE IT'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1400));
        expect(solveCount, 0);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('final Crystal Core activates all three phases before completion',
      (tester) async {
    var solveCount = 0;
    await _pumpStage(tester, stage: 8, onSolved: () => solveCount++);

    await tester.tap(find.byKey(const ValueKey('crystal-cell-6-2')));
    await tester.pump();
    expect(solveCount, 0);

    const phaseRotations = [
      [(5, 2)],
      [(5, 2), (1, 2)],
      [(5, 2), (1, 2), (4, 6)],
    ];
    for (var phase = 0; phase < phaseRotations.length; phase++) {
      for (final (row, column) in phaseRotations[phase]) {
        await tester.tap(
          find.byKey(ValueKey('crystal-cell-$row-$column')),
        );
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 1400));
    }

    expect(solveCount, 1);
  });
}
