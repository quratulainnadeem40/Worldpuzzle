import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/shape_match.dart';

void main() {
  testWidgets('all eight Mars levels accept matching pieces and solve once',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var solveCount = 0;
    for (var stage = 1; stage <= 8; stage++) {
      final pieceCount = stage <= 4 ? 6 : 8;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: ShapeMatchWidget(
                key: ValueKey(stage),
                stage: stage,
                hintTrigger: 0,
                onSolved: () => solveCount++,
              ),
            ),
          ),
        ),
      );

      expect(
        find.text('0/$pieceCount'),
        findsOneWidget,
        reason: 'Missing progress count at Mars level $stage',
      );
      for (var piece = 0; piece < pieceCount; piece++) {
        final source = tester.getCenter(
          find.byKey(ValueKey('mars-piece-$piece')),
        );
        final target = tester.getCenter(
          find.byKey(ValueKey('mars-slot-$piece')),
        );
        await tester.dragFrom(source, target - source);
        await tester.pumpAndSettle();
        expect(find.text('${piece + 1}/$pieceCount'), findsOneWidget);
      }

      expect(solveCount, stage);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'wrong Mars pieces stay placed and can be moved to the right slot',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 780,
            child: ShapeMatchWidget(
              stage: 2,
              hintTrigger: 0,
              onSolved: () {},
            ),
          ),
        ),
      ),
    );

    final source = tester.getCenter(find.byKey(const ValueKey('mars-piece-0')));
    final wrongTarget =
        tester.getCenter(find.byKey(const ValueKey('mars-slot-1')));
    await tester.dragFrom(source, wrongTarget - source);
    await tester.pump();
    expect(find.text('0/6'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('mars-board-piece-0')),
      findsOneWidget,
    );
    expect(find.textContaining('WRONG POSITION'), findsOneWidget);
    expect(find.byIcon(Icons.error_rounded), findsNWidgets(2));

    final misplacedPiece =
        tester.getCenter(find.byKey(const ValueKey('mars-board-piece-0')));
    final correctTarget =
        tester.getCenter(find.byKey(const ValueKey('mars-slot-0')));
    await tester.dragFrom(misplacedPiece, correctTarget - misplacedPiece);
    await tester.pump();
    expect(find.text('1/6'), findsOneWidget);
    expect(find.byIcon(Icons.error_rounded), findsNothing);

    Widget hintPuzzle(int hintTrigger) => MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: ShapeMatchWidget(
                key: const ValueKey('mars-hint-reset'),
                stage: 2,
                hintTrigger: hintTrigger,
                onSolved: () {},
              ),
            ),
          ),
        );
    await tester.pumpWidget(hintPuzzle(0));
    await tester.pumpWidget(hintPuzzle(1));
    expect(find.byIcon(Icons.lightbulb_rounded), findsWidgets);
    expect(find.text('0/6'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('restored completed Mars puzzle stays solved', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 780,
            child: ShapeMatchWidget(
              stage: 1,
              hintTrigger: 0,
              initialState: const {
                'slots': [0, 1, 2, 3, 4, 5],
                'completed': true,
              },
              onSolved: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('6/6'), findsOneWidget);
    expect(find.byKey(const ValueKey('mars-wrong-position')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mars levels remain playable through Level 100', (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final stage in [15, 16, 20, 30, 50, 100, 101]) {
      final pieceCount = stage;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 780,
              child: ShapeMatchWidget(
                key: ValueKey('generated-mars-$stage'),
                stage: stage,
                hintTrigger: 0,
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(ValueKey('mars-board-mars-level-$stage')),
        findsOneWidget,
      );
      expect(find.text('0/$pieceCount'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('mars-piece-tray-scroll')),
        findsOneWidget,
      );
      final board = find.byKey(ValueKey('mars-board-mars-level-$stage'));
      final boardScroll =
          find.descendant(of: board, matching: find.byType(Scrollable)).first;
      final configuration = jsonDecode(
        marsLevelConfigurationJson(stage),
      ) as Map<String, dynamic>;
      final firstVisiblePiece =
          (configuration['targetOrder'] as List<dynamic>).first as int;
      expect(
        find.byKey(ValueKey('mars-slot-$firstVisiblePiece')),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('mars-slot-${pieceCount - 1}')),
        100,
        scrollable: boardScroll,
        maxScrolls: 30,
      );
      expect(
        find.byKey(ValueKey('mars-slot-${pieceCount - 1}')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

  test('generated Mars levels have unique stable, solvable configurations', () {
    final configurations = List.generate(
      92,
      (index) => marsLevelConfigurationJson(index + 9),
    );
    expect(configurations.toSet(), hasLength(configurations.length));

    for (var stage = 9; stage <= 100; stage++) {
      final configuration = jsonDecode(
        marsLevelConfigurationJson(stage),
      ) as Map<String, dynamic>;
      expect(configuration['levelId'], 'mars-level-$stage');
      final pieces = configuration['pieces'] as List<dynamic>;
      final targetOrder =
          (configuration['targetOrder'] as List<dynamic>).cast<int>();
      expect(pieces, hasLength(stage));
      expect(targetOrder.toSet(), hasLength(stage));
      expect(
          targetOrder.toSet(), Set<int>.from(List.generate(stage, (i) => i)));
      expect(
          marsLevelConfigurationJson(stage), marsLevelConfigurationJson(stage));
    }

    expect(marsDifficultyForStage(16), 'ADVANCED');
    expect(marsDifficultyForStage(251), 'GRANDMASTER');
    expect(marsDifficultyForStage(501), 'COSMIC');
    expect(marsDifficultyForStage(1001), 'INFINITE');
  });
}
