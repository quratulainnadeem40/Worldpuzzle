import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_puzzle/puzzle/jungle_path_model.dart';
import 'package:world_puzzle/puzzle/jungle_path_widget.dart';

void main() {
  group('Jungle Planet handcrafted path levels', () {
    test('all eight puzzles have distinct layouts and pair progression', () {
      expect(junglePathLevels, hasLength(8));
      expect(
        junglePathLevels.map((level) => level.name).toSet(),
        hasLength(8),
      );
      expect(
        junglePathLevels.map((level) => level.pairs.length),
        [3, 4, 4, 4, 5, 5, 6, 7],
      );

      final layouts = junglePathLevels
          .map((level) => [
                level.rows,
                level.columns,
                level.obstacles.toList()..sort(),
                for (final pair in level.pairs)
                  [pair.start, pair.goal, pair.solution],
              ].toString())
          .toSet();
      expect(layouts, hasLength(8));
    });

    test('every configured route is valid and all pairs fit without overlap',
        () {
      for (final level in junglePathLevels) {
        expect(
          JunglePathRules.isSolvedConfiguration(level),
          isTrue,
          reason: '${level.name} must have a valid complete solution.',
        );

        final occupied = <int>{};
        for (final pair in level.pairs) {
          expect(
            JunglePathRules.isValidRoute(
              level,
              pair,
              pair.solution,
              occupiedCells: occupied,
            ),
            isTrue,
            reason: '${level.name}: ${pair.name} route must be legal.',
          );
          expect(pair.solution.toSet().intersection(occupied), isEmpty);
          occupied.addAll(pair.solution);
        }
      }
    });

    test('route rules reject collisions, rocks, gaps, and self-crossing', () {
      final level = junglePathLevels.first;
      final pair = level.pairs.first;

      expect(
        JunglePathRules.isValidRoute(level, pair, pair.solution),
        isTrue,
      );
      expect(
        JunglePathRules.isValidRoute(
            level, pair, pair.solution.reversed.toList()),
        isTrue,
      );
      expect(JunglePathRules.isValidRoute(level, pair, []), isFalse);
      expect(
        JunglePathRules.isValidRoute(
          level,
          pair,
          pair.solution,
          occupiedCells: {pair.solution[1]},
        ),
        isFalse,
      );
      expect(
        JunglePathRules.isValidRoute(level, pair, [0, 4, 5, 6]),
        isFalse,
      );
      expect(
        JunglePathRules.isValidRoute(level, pair, [0, 1, 2, 6, 2, 6]),
        isFalse,
      );
    });
  });

  testWidgets('all Jungle boards fit narrow and landscape Android viewports',
      (tester) async {
    const sizes = [Size(320, 568), Size(393, 852), Size(640, 360)];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      for (var stage = 1; stage <= 8; stage++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: JunglePathWidget(
                  key: ValueKey(stage),
                  stage: stage,
                  hintTrigger: 0,
                  onSolved: () {},
                ),
              ),
            ),
          ),
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'Jungle level $stage at ${size.width}x${size.height}',
        );
      }
    }
  });

  testWidgets('dragging all three Jungle Trail routes completes the level',
      (tester) async {
    var solved = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JunglePathWidget(
            key: const ValueKey('current'),
            stage: 1,
            hintTrigger: 0,
            onSolved: () => solved = true,
          ),
        ),
      ),
    );

    var boardRect = tester.getRect(find.byKey(const ValueKey('jungle-board')));
    final partialPath = await tester.startGesture(_cellCenter(boardRect, 4, 0));
    await partialPath.moveTo(_cellCenter(boardRect, 4, 1));
    await partialPath.up();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JunglePathWidget(
            key: const ValueKey('current'),
            stage: 1,
            hintTrigger: 1,
            onSolved: () => solved = true,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JunglePathWidget(
            key: const ValueKey('reset'),
            stage: 1,
            hintTrigger: 1,
            onSolved: () => solved = true,
          ),
        ),
      ),
    );
    boardRect = tester.getRect(find.byKey(const ValueKey('jungle-board')));
    const routes = [
      [0, 1, 2, 6],
      [3, 7, 11],
      [12, 13, 14, 15],
    ];
    for (final route in routes) {
      final start = _cellCenter(boardRect, 4, route.first);
      final gesture = await tester.startGesture(start);
      for (final cell in route.skip(1)) {
        await gesture.moveTo(_cellCenter(boardRect, 4, cell));
      }
      await gesture.up();
      await tester.pump();
    }

    expect(solved, isTrue);
  });

  testWidgets('vertical path drawing does not scroll the surrounding screen',
      (tester) async {
    tester.view.physicalSize = const Size(320, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            controller: controller,
            child: Column(
              children: [
                const SizedBox(height: 100),
                JunglePathWidget(
                  stage: 1,
                  hintTrigger: 0,
                  onSolved: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.byKey(const ValueKey('jungle-board')));
    await tester.pumpAndSettle();
    final initialOffset = controller.offset;

    final boardRect =
        tester.getRect(find.byKey(const ValueKey('jungle-board')));
    final gesture = await tester.startGesture(_cellCenter(boardRect, 4, 3));
    await gesture.moveTo(_cellCenter(boardRect, 4, 7));
    await gesture.moveTo(_cellCenter(boardRect, 4, 11));
    await gesture.up();
    await tester.pump();

    expect(controller.offset, initialOffset);
  });
}

Offset _cellCenter(Rect board, int columns, int cell) {
  final cellSize = board.width / columns;
  return Offset(
    board.left + (cell % columns + 0.5) * cellSize,
    board.top + (cell ~/ columns + 0.5) * cellSize,
  );
}
