import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/puzzle/crystal_slide_widget.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/model/crystal_light_path_model.dart';

void main() {
  testWidgets('all eight configured solutions can be completed in the UI',
      (tester) async {
    final oldSoundEnabled = FeedbackService.soundEnabled;
    final oldVibrationEnabled = FeedbackService.vibrationEnabled;
    addTearDown(() {
      FeedbackService.soundEnabled = oldSoundEnabled;
      FeedbackService.vibrationEnabled = oldVibrationEnabled;
    });
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;

    for (final level in crystalLevels) {
      var solveCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CrystalSlideWidget(
                key: ValueKey('solution-${level.number}'),
                stage: level.number,
                hintTrigger: 0,
                onSolved: () => solveCount++,
              ),
            ),
          ),
        ),
      );

      for (final element in level.elements.where(
        (element) =>
            element.isRotatable &&
            element.initialRotation != element.solutionRotation,
      )) {
        await tester.tap(
          find.byKey(
            ValueKey(
              'crystal-cell-${element.point.row}-${element.point.column}',
            ),
          ),
        );
        await tester.pump();
      }

      await tester.pump(const Duration(milliseconds: 1400));
      expect(
        solveCount,
        1,
        reason: 'Level ${level.number} should solve through mirror/prism taps.',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('Crystal hint previews the solution and reset clears it',
      (tester) async {
    const puzzleKey = ValueKey('crystal-puzzle');
    Widget buildPuzzle(int hintTrigger, Key key) {
      return MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CrystalSlideWidget(
              key: key,
              stage: 1,
              hintTrigger: hintTrigger,
              onSolved: () {},
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildPuzzle(0, puzzleKey));
    await tester.pumpWidget(buildPuzzle(1, puzzleKey));
    expect(find.text('HINT: SET THE MIRROR TO /'), findsOneWidget);
    expect(find.text('GOLDEN PATH = SOLUTION PREVIEW'), findsNothing);

    await tester.pumpWidget(buildPuzzle(1, const ValueKey('reset')));
    expect(find.text('HINT: SET THE MIRROR TO /'), findsNothing);
    expect(find.text('TAP A MIRROR OR PRISM TO ROTATE IT'), findsOneWidget);
  });

  testWidgets('solving Level 1 animates and sends completion exactly once',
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

    await tester.tap(find.byKey(const ValueKey('crystal-cell-5-2')));
    await tester.pump();
    expect(find.text('CRYSTAL ENERGY RESTORED!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1400));
    expect(solveCount, 1);

    await tester.tap(find.byKey(const ValueKey('crystal-cell-5-2')));
    await tester.pump();
    expect(solveCount, 1);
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
    await tester.tap(find.byKey(const ValueKey('crystal-cell-5-2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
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
    expect(find.text('LEVEL 2  •  EASY'), findsOneWidget);
    expect(state.stageStars['8_1'], 3);
  });
}
