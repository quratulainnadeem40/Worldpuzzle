import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/puzzle/jungle_path_model.dart';
import 'package:world_puzzle/puzzle/jungle_path_widget.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  group('Jungle Planet handcrafted path levels', () {
    test('generated levels beyond 100 have unique playable routes', () {
      final levels =
          [9, 15, 30, 50, 100, 101].map(junglePathLevelForStage).toList();
      expect(
          levels.map((level) => level.name).toSet(), hasLength(levels.length));
      expect(
        levels.map((level) => level.pairs.single.solution.join(',')).toSet(),
        hasLength(levels.length),
      );
      for (final level in levels) {
        expect(JunglePathRules.isSolvedConfiguration(level), isTrue);
      }
      expect(levels.last.pairs.single.solution.length,
          greaterThan(levels.first.pairs.single.solution.length));
    });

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

  testWidgets('all eight configured Jungle solutions work through touch drags',
      (tester) async {
    for (final level in junglePathLevels) {
      var solveCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: JunglePathWidget(
              key: ValueKey('touch-level-${level.number}'),
              stage: level.number,
              hintTrigger: 0,
              onSolved: () => solveCount++,
            ),
          ),
        ),
      );

      final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));
      for (final pair in level.pairs) {
        final gesture = await tester.startGesture(
          _cellCenter(board, level.columns, pair.solution.first),
        );
        for (final cell in pair.solution.skip(1)) {
          await gesture.moveTo(_cellCenter(board, level.columns, cell));
        }
        await gesture.up();
        await tester.pump();
      }

      expect(
        solveCount,
        1,
        reason:
            'Level ${level.number} should complete from its displayed routes.',
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('fast drags interpolate across skipped neighboring cells',
      (tester) async {
    var solved = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JunglePathWidget(
            stage: 1,
            hintTrigger: 0,
            onSolved: () => solved = true,
          ),
        ),
      ),
    );

    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));
    const shortcuts = [
      [0, 2, 6],
      [3, 11],
      [12, 14, 15],
    ];
    for (final route in shortcuts) {
      final gesture = await tester.startGesture(
        _cellCenter(board, 4, route.first),
      );
      for (final cell in route.skip(1)) {
        await gesture.moveTo(_cellCenter(board, 4, cell));
      }
      await gesture.up();
      await tester.pump();
    }

    expect(solved, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Jungle rejects rocks and wrong endpoints during a real drag',
      (tester) async {
    var solveCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JunglePathWidget(
            stage: 1,
            hintTrigger: 0,
            onSolved: () => solveCount++,
          ),
        ),
      ),
    );

    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));
    final firstPair = await tester.startGesture(_cellCenter(board, 4, 0));
    await firstPair.moveTo(_cellCenter(board, 4, 4));
    await firstPair.moveTo(_cellCenter(board, 4, 1));
    await firstPair.moveTo(_cellCenter(board, 4, 2));
    await firstPair.moveTo(_cellCenter(board, 4, 3));
    await firstPair.moveTo(_cellCenter(board, 4, 6));
    await firstPair.up();
    await tester.pump();

    for (final route in const [
      [3, 7, 11],
      [12, 13, 14, 15],
    ]) {
      final gesture = await tester.startGesture(
        _cellCenter(board, 4, route.first),
      );
      for (final cell in route.skip(1)) {
        await gesture.moveTo(_cellCenter(board, 4, cell));
      }
      await gesture.up();
      await tester.pump();
    }

    expect(solveCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A: unfinished Yellow stays independent while Blue completes',
      (tester) async {
    var solveCount = 0;
    await _pumpJungle(tester, stage: 2, onSolved: () => solveCount++);
    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));

    await _dragCells(tester, board, 5, [0, 1]);
    await _dragCells(tester, board, 5, [24, 23, 18, 13, 8]);
    expect(_connectionProgress(tester), startsWith('CONNECTED 1/4'));

    await _dragCells(tester, board, 5, [1, 2, 7, 12]);
    expect(_connectionProgress(tester), startsWith('CONNECTED 2/4'));
    expect(solveCount, 0);

    await _dragCells(tester, board, 5, [4, 9, 14, 19]);
    expect(_connectionProgress(tester), startsWith('CONNECTED 3/4'));
    await _dragCells(tester, board, 5, [20, 21, 16, 15, 10]);
    expect(solveCount, 1);
  });

  testWidgets('C: disconnecting Blue preserves Yellow and Green',
      (tester) async {
    var solveCount = 0;
    await _pumpJungle(tester, stage: 2, onSolved: () => solveCount++);
    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));

    for (final route in const [
      [0, 1, 2, 7, 12],
      [24, 23, 18, 13, 8],
      [4, 9, 14, 19],
      [20, 21, 16, 15, 10],
    ]) {
      await _dragCells(tester, board, 5, route);
    }
    expect(_connectionProgress(tester), startsWith('CONNECTED 4/4'));
    expect(solveCount, 1);

    await _dragCells(tester, board, 5, [24]);
    expect(_connectionProgress(tester), startsWith('CONNECTED 3/4'));
    expect(solveCount, 1);
  });

  testWidgets('D: a disconnected color can reconnect without duplicates',
      (tester) async {
    var solveCount = 0;
    await _pumpJungle(tester, onSolved: () => solveCount++);
    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));

    for (final route in const [
      [0, 1, 2, 6],
      [3, 7, 11],
      [12, 13, 14, 15],
    ]) {
      await _dragCells(tester, board, 4, route);
    }

    for (var cycle = 0; cycle < 2; cycle++) {
      await _dragCells(tester, board, 4, [11]);
      expect(_connectionProgress(tester), startsWith('CONNECTED 2/3'));
      await _dragCells(tester, board, 4, [11, 7, 3]);
      expect(_connectionProgress(tester), startsWith('CONNECTED 3/3'));
      expect(solveCount, cycle + 2);
    }
  });

  testWidgets('E: cross-color endpoints show feedback without damaging paths',
      (tester) async {
    var solveCount = 0;
    await _pumpJungle(tester, stage: 2, onSolved: () => solveCount++);
    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));

    await _dragCells(tester, board, 5, [4, 9, 14, 19]);
    expect(_connectionProgress(tester), startsWith('CONNECTED 1/4'));
    await _dragCells(tester, board, 5, [0, 1, 2, 7, 8]);
    expect(find.text('MATCH THE SAME COLOR DOTS'), findsOneWidget);
    expect(_connectionProgress(tester), startsWith('CONNECTED 1/4'));
    await tester.pump(const Duration(milliseconds: 510));

    await _dragCells(tester, board, 5, [8, 13, 18, 19]);
    expect(find.text('MATCH THE SAME COLOR DOTS'), findsOneWidget);
    expect(_connectionProgress(tester), startsWith('CONNECTED 1/4'));
    expect(solveCount, 0);
    await tester.pump(const Duration(milliseconds: 510));

    await _dragCells(tester, board, 5, [0, 1, 2, 7, 12]);
    await _dragCells(tester, board, 5, [24, 23, 18, 13, 8]);
    await _dragCells(tester, board, 5, [20, 21, 16, 15, 10]);
    expect(solveCount, 1);
  });

  testWidgets('F: releasing an unfinished path does not count as connected',
      (tester) async {
    var solveCount = 0;
    await _pumpJungle(tester, onSolved: () => solveCount++);
    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));

    await _dragCells(tester, board, 4, [12, 13]);
    expect(_connectionProgress(tester), startsWith('CONNECTED 0/3'));

    await _dragCells(tester, board, 4, [3, 7, 11]);
    expect(_connectionProgress(tester), startsWith('CONNECTED 1/3'));
    expect(solveCount, 0);
  });

  testWidgets('Jungle hints follow the remaining pair without auto-connecting',
      (tester) async {
    var solveCount = 0;
    await _pumpJungle(tester, onSolved: () => solveCount++);
    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));

    await _dragCells(tester, board, 4, [0, 1]);
    await _dragCells(tester, board, 4, [3, 7, 11]);

    await _pumpJungle(
      tester,
      hintTrigger: 1,
      onSolved: () => solveCount++,
    );
    expect(find.text('HINT: EMERALD PATH'), findsOneWidget);
    expect(_connectionProgress(tester), startsWith('CONNECTED 1/3'));
    expect(solveCount, 0);
  });

  testWidgets('G: repeated disconnects keep each color state independent',
      (tester) async {
    var solveCount = 0;
    await _pumpJungle(tester, onSolved: () => solveCount++);
    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));

    await _dragCells(tester, board, 4, [0, 1, 2, 6]);
    await _dragCells(tester, board, 4, [3, 7, 11]);
    for (var cycle = 0; cycle < 3; cycle++) {
      await _dragCells(tester, board, 4, [3]);
      expect(_connectionProgress(tester), startsWith('CONNECTED 1/3'));
      await _dragCells(tester, board, 4, [3, 7, 11]);
      expect(_connectionProgress(tester), startsWith('CONNECTED 2/3'));
    }
    expect(solveCount, 0);
  });

  testWidgets('Jungle gameplay awards once and unlocks the following level',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    for (var planetId = 1; planetId < 6; planetId++) {
      for (var stage = 1; stage <= 15; stage++) {
        state.stageStars['${planetId}_$stage'] = 3;
      }
    }
    final oldSoundEnabled = FeedbackService.soundEnabled;
    final oldVibrationEnabled = FeedbackService.vibrationEnabled;
    addTearDown(() {
      FeedbackService.soundEnabled = oldSoundEnabled;
      FeedbackService.vibrationEnabled = oldVibrationEnabled;
    });
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;

    final initialCoins = state.coins;
    final initialGems = state.gems;
    final junglePlanet = kPlanets.firstWhere((planet) => planet.id == 6);
    await tester.pumpWidget(
      MaterialApp(home: GameplayScreen(planet: junglePlanet, stage: 1)),
    );

    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));
    for (final route in const [
      [0, 1, 2, 6],
      [3, 7, 11],
      [12, 13, 14, 15],
    ]) {
      final gesture =
          await tester.startGesture(_cellCenter(board, 4, route.first));
      for (final cell in route.skip(1)) {
        await gesture.moveTo(_cellCenter(board, 4, cell));
      }
      await gesture.up();
      await tester.pump();
    }

    await tester.pump(const Duration(milliseconds: 350));
    await tester.idle();
    await tester.pump();
    expect(state.stageStars['6_1'], 3);
    expect(state.coins, initialCoins + 120);
    expect(state.gems, initialGems + 10);
    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);

    await tester.tap(find.text('NEXT LEVEL  ▶'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('River Crossing'), findsOneWidget);
  });

  testWidgets('H: edit mode updates completion when a path is removed',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    for (var planetId = 1; planetId < 6; planetId++) {
      for (var stage = 1; stage <= 15; stage++) {
        state.stageStars['${planetId}_$stage'] = 3;
      }
    }
    state.stageStars['6_1'] = 3;
    final oldSoundEnabled = FeedbackService.soundEnabled;
    final oldVibrationEnabled = FeedbackService.vibrationEnabled;
    addTearDown(() {
      FeedbackService.soundEnabled = oldSoundEnabled;
      FeedbackService.vibrationEnabled = oldVibrationEnabled;
    });
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;

    final initialCoins = state.coins;
    final junglePlanet = kPlanets.firstWhere((planet) => planet.id == 6);
    await tester.pumpWidget(
      MaterialApp(home: GameplayScreen(planet: junglePlanet, stage: 2)),
    );
    final board = tester.getRect(find.byKey(const ValueKey('jungle-board')));
    for (final route in const [
      [0, 1, 2, 7, 12],
      [24, 23, 18, 13, 8],
      [4, 9, 14, 19],
      [20, 21, 16, 15, 10],
    ]) {
      await _dragCells(tester, board, 5, route);
    }
    await tester.pump(const Duration(milliseconds: 350));
    await tester.idle();
    await tester.pump();

    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);
    expect(state.coins, initialCoins + 120);
    expect(_connectionProgress(tester), startsWith('CONNECTED 4/4'));

    await tester.tap(find.text('EDIT CONNECTIONS'));
    await tester.pump();
    await _dragCells(tester, board, 5, [24]);
    expect(find.text('LEVEL COMPLETED!'), findsNothing);
    expect(_connectionProgress(tester), startsWith('CONNECTED 3/4'));
    expect(state.stageStars['6_2'], 3);

    await _dragCells(tester, board, 5, [24, 23, 18, 13, 8]);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.idle();
    await tester.pump();
    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);
    expect(state.coins, initialCoins + 120);
    expect(state.stageStars['6_2'], 3);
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

Future<void> _pumpJungle(
  WidgetTester tester, {
  int stage = 1,
  int hintTrigger = 0,
  required VoidCallback onSolved,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: JunglePathWidget(
          stage: stage,
          hintTrigger: hintTrigger,
          onSolved: onSolved,
        ),
      ),
    ),
  );
}

Future<void> _dragCells(
  WidgetTester tester,
  Rect board,
  int columns,
  List<int> cells,
) async {
  final gesture =
      await tester.startGesture(_cellCenter(board, columns, cells.first));
  for (final cell in cells.skip(1)) {
    await gesture.moveTo(_cellCenter(board, columns, cell));
  }
  await gesture.up();
  await tester.pump();
}

String _connectionProgress(WidgetTester tester) {
  return tester
      .widget<Text>(
        find.byKey(const ValueKey('jungle-connection-progress')),
      )
      .data!;
}

Offset _cellCenter(Rect board, int columns, int cell) {
  final cellSize = board.width / columns;
  return Offset(
    board.left + (cell % columns + 0.5) * cellSize,
    board.top + (cell ~/ columns + 0.5) * cellSize,
  );
}
