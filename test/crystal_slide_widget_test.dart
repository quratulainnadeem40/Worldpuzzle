import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/puzzle/crystal_slide_widget.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';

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

  testWidgets('Crystal board fits compact, standard, and landscape screens',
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
    await GameState.instance.init();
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

    final state = GameState.instance;
    expect(state.stageStars['8_1'], 3);
    expect(state.coins, 1370);
    expect(state.gems, 160);
    expect(find.text('PUZZLE COMPLETE!'), findsOneWidget);
    expect(find.text('+120 Coins  •  +10 Gems'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(state.coins, 1370);
    expect(state.gems, 160);

    await tester.tap(find.text('NEXT LEVEL  ▶'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('LEVEL 2 • Crystal Maze'), findsOneWidget);
    expect(state.stageStars['8_1'], 3);
  });
}
