import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/model/crystal_light_path_model.dart';
import 'package:world_puzzle/puzzle/crystal_slide_widget.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';

void _unlockPlanetForTest(GameState state, int planetId) {
  for (var completedPlanet = 1; completedPlanet < planetId; completedPlanet++) {
    for (var stage = 1; stage <= 15; stage++) {
      state.stageStars['${completedPlanet}_$stage'] = 3;
    }
  }
}

Future<void> _solveJigsaw(WidgetTester tester) async {
  for (final piece in [8, 2, 6, 1, 7, 3, 5, 0, 4]) {
    final pieceFinder = find.byKey(ValueKey('crystal-jigsaw-piece-$piece'));
    await tester.pump(const Duration(milliseconds: 50));
    final start = tester.getCenter(pieceFinder);
    final target = tester.getCenter(
      find.byKey(ValueKey('crystal-jigsaw-slot-$piece')),
    );
    await tester.dragFrom(start, target - start);
    await tester.pump();
  }
}

Future<void> _solveEnergyBoard(WidgetTester tester) async {
  final board =
      tester.getRect(find.byKey(const ValueKey('crystal-energy-board')));
  Offset centerOfCell(int cell) => Offset(
        board.left + (cell % 6 + .5) * board.width / 6,
        board.top + (cell ~/ 6 + .5) * board.height / 6,
      );

  const routes = [
    [24, 18, 12, 6],
    [2, 3, 4, 5],
    [23, 29, 35],
  ];
  for (var index = 0; index < routes.length; index++) {
    final route = routes[index];
    final gesture = await tester.startGesture(centerOfCell(route.first));
    for (final cell in route.skip(1)) {
      await gesture.moveTo(centerOfCell(cell));
    }
    await gesture.up();
    await tester.pump();
    expect(find.textContaining('CONNECTED ${index + 1}/3'), findsOneWidget);
  }
}

void main() {
  testWidgets('all eight Crystal Planet levels use distinct game boards',
      (tester) async {
    const boardKeys = [
      'crystal-jigsaw-slot-0',
      'crystal-maze-board',
      'crystal-sliding-board',
      'crystal-memory-board',
      'crystal-match-three-board',
      'crystal-energy-board',
      'crystal-logic-answer-20',
      'crystal-cell-5-2',
    ];
    const levelNames = [
      'Crystal Jigsaw',
      'Crystal Maze',
      'Crystal Sliding Puzzle',
      'Crystal Memory',
      'Crystal Match',
      'Energy Connection',
      'Crystal Logic',
    ];

    for (var stage = 1; stage <= 8; stage++) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CrystalSlideWidget(
                key: ValueKey('unique-level-$stage'),
                stage: stage,
                hintTrigger: 0,
                onSolved: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(ValueKey(boardKeys[stage - 1])), findsOneWidget);
      if (stage < 8) {
        expect(find.textContaining(levelNames[stage - 1]), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Crystal hints work and resetting restores the selected level',
      (tester) async {
    Widget buildPuzzle(int hintTrigger, int resetSeed) {
      return MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CrystalSlideWidget(
              key: ValueKey('crystal-reset-$resetSeed'),
              stage: 3,
              hintTrigger: hintTrigger,
              onSolved: () {},
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildPuzzle(0, 0));
    await tester.pumpWidget(buildPuzzle(1, 0));
    await tester.tap(find.byKey(const ValueKey('crystal-slide-tile-7')));
    await tester.pump();
    expect(find.textContaining('MOVES 1'), findsOneWidget);

    await tester.pumpWidget(buildPuzzle(1, 1));
    expect(find.textContaining('MOVES 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing Crystal stage in place reinitializes the puzzle',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CrystalSlideWidget(
              stage: 9,
              hintTrigger: 0,
              onSolved: () {},
            ),
          ),
        ),
      ),
    );
    final stage9Name = crystalLevelForStage(9).name.toUpperCase();
    expect(find.textContaining(stage9Name), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CrystalSlideWidget(
              stage: 10,
              hintTrigger: 0,
              onSolved: () {},
            ),
          ),
        ),
      ),
    );
    final stage10Name = crystalLevelForStage(10).name.toUpperCase();
    expect(find.textContaining(stage10Name), findsOneWidget);
    expect(find.textContaining(stage9Name), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('solving Level 1 jigsaw sends completion exactly once',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var solveCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CrystalSlideWidget(
              stage: 1,
              hintTrigger: 0,
              onSolved: () => solveCount++,
            ),
          ),
        ),
      ),
    );

    await _solveJigsaw(tester);
    expect(solveCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Crystal jigsaw keeps wrong pieces movable until corrected',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CrystalSlideWidget(
              stage: 1,
              hintTrigger: 0,
              onSolved: () {},
            ),
          ),
        ),
      ),
    );

    final piece8 = find.byKey(const ValueKey('crystal-jigsaw-piece-8'));
    var start = tester.getCenter(piece8);
    var target = tester.getCenter(
      find.byKey(const ValueKey('crystal-jigsaw-slot-0')),
    );
    await tester.dragFrom(start, target - start);
    await tester.pump();

    expect(
      find.byKey(const ValueKey('crystal-jigsaw-board-piece-8')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.error_rounded), findsOneWidget);

    start = tester.getCenter(
      find.byKey(const ValueKey('crystal-jigsaw-board-piece-8')),
    );
    target = tester.getCenter(
      find.byKey(const ValueKey('crystal-jigsaw-slot-8')),
    );
    await tester.dragFrom(start, target - start);
    await tester.pump();
    expect(find.byIcon(Icons.error_rounded), findsNothing);

    for (final piece in [2, 6, 1, 7, 3, 5, 0, 4]) {
      final source = tester.getCenter(
        find.byKey(ValueKey('crystal-jigsaw-piece-$piece')),
      );
      final destination = tester.getCenter(
        find.byKey(ValueKey('crystal-jigsaw-slot-$piece')),
      );
      await tester.dragFrom(source, destination - source);
      await tester.pump();
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('Crystal board fits compact, standard, and landscape screens',
      (tester) async {
    const sizes = [Size(320, 568), Size(393, 852), Size(640, 360)];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      for (final stage in [1, 2, 3, 4, 5, 6, 7, 8, 9, 100]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: CrystalSlideWidget(
                  key: ValueKey('${size.width}-$stage'),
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
          reason: 'Crystal level $stage at ${size.width}x${size.height}',
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
    }
  });

  testWidgets('Crystal completion awards once and unlocks the next level',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    _unlockPlanetForTest(state, 8);
    final oldSoundEnabled = FeedbackService.soundEnabled;
    final oldVibrationEnabled = FeedbackService.vibrationEnabled;
    addTearDown(() {
      FeedbackService.soundEnabled = oldSoundEnabled;
      FeedbackService.vibrationEnabled = oldVibrationEnabled;
    });
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;

    final crystalPlanet = kPlanets.firstWhere((planet) => planet.id == 8);
    await tester.pumpWidget(
      MaterialApp(
        home: GameplayScreen(planet: crystalPlanet, stage: 1),
      ),
    );
    await _solveJigsaw(tester);
    await tester.idle();
    await tester.pump();

    expect(state.stageStars['8_1'], 3);
    expect(state.coins, 120);
    expect(state.gems, 10);
    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);
    expect(find.text('+120 Coins  •  +10 Diamonds'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(state.coins, 120);
    expect(state.gems, 10);

    await tester.tap(find.text('NEXT LEVEL  ▶'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('LEVEL 2 • Crystal Maze'), findsOneWidget);
    expect(state.stageStars['8_1'], 3);
  });

  testWidgets('Crystal Levels 6–8 progress and award each clear exactly once',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    _unlockPlanetForTest(state, 8);
    for (var stage = 1; stage <= 5; stage++) {
      state.stageStars['8_$stage'] = 3;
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
    final crystalPlanet = kPlanets.firstWhere((planet) => planet.id == 8);

    await tester.pumpWidget(
      MaterialApp(home: GameplayScreen(planet: crystalPlanet, stage: 6)),
    );
    await _solveEnergyBoard(tester);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.idle();
    await tester.pump();

    expect(find.textContaining('CONNECTED 3/3'), findsOneWidget);
    expect(state.stageStars['8_6'], 3);
    expect(state.coins, initialCoins + 120);
    expect(state.gems, initialGems + 10);
    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);

    for (final stage in [7, 8]) {
      await tester.tap(find.text('NEXT LEVEL  ▶'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      if (stage == 7) {
        for (final answer in [20, 48, 25]) {
          await tester.tap(
            find.byKey(ValueKey('crystal-logic-answer-$answer')),
          );
          await tester.pump();
        }
      } else {
        const phaseRotations = [
          [(5, 2)],
          [(5, 2), (1, 2)],
          [(5, 2), (1, 2), (4, 6)],
        ];
        for (final phase in phaseRotations) {
          for (final (row, column) in phase) {
            await tester.tap(
              find.byKey(ValueKey('crystal-cell-$row-$column')),
            );
            await tester.pump();
          }
          await tester.pump(const Duration(milliseconds: 1400));
        }
      }

      await tester.pump(const Duration(milliseconds: 350));
      await tester.idle();
      await tester.pump();
      expect(state.stageStars['8_$stage'], 3);
    }

    expect(state.coins, initialCoins + 360);
    expect(state.gems, initialGems + 30);
    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(state.coins, initialCoins + 360);
    expect(state.gems, initialGems + 30);
  });
}
