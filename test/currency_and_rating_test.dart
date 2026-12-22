import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/model/hub_modal.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/screens/home_screen.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mistake thresholds award three, two, then one star', () {
    expect(starsForMistakes(0), 3);
    expect(starsForMistakes(3), 3);
    expect(starsForMistakes(4), 2);
    expect(starsForMistakes(6), 2);
    expect(starsForMistakes(7), 1);
    expect(starsForMistakes(20), 1);
    expect(() => starsForMistakes(-1), throwsArgumentError);
  });

  test('wallet starts empty and level rewards persist without duplicates',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    expect(state.coins, 0);
    expect(state.gems, 0);

    final firstReward = await state.recordStageWin(1, 1, 1);
    expect(firstReward.coins, 60);
    expect(firstReward.gems, 2);
    expect(state.stageStars['1_1'], 1);

    final improvementReward = await state.recordStageWin(1, 1, 3);
    expect(improvementReward.coins, 60);
    expect(improvementReward.gems, 8);
    expect(state.stageStars['1_1'], 3);

    final repeatedReward = await state.recordStageWin(1, 1, 2);
    expect(repeatedReward.coins, 0);
    expect(repeatedReward.gems, 0);
    expect(state.stageStars['1_1'], 3);

    await state.recordStageWin(1, 2, 2);
    final savedCoins = state.coins;
    final savedGems = state.gems;
    await state.init();

    expect(state.coins, savedCoins);
    expect(state.gems, savedGems);
    expect(state.stageStars['1_1'], 3);
    expect(state.stageStars['1_2'], 2);
  });

  test('incomplete gameplay snapshots persist and clear on level completion',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();

    final progress = <String, dynamic>{
      'planetId': 1,
      'stage': 3,
      'mistakes': 2,
      'attempts': 4,
      'hintUses': 1,
      'elapsedMilliseconds': 12345,
      'completionProcessed': false,
      'puzzleState': {
        'slots': [0, null, 2, null],
      },
    };
    await state.saveGameplayProgress(progress);
    await state.init();
    expect(state.activeGameplay, progress);

    await state.recordStageWin(1, 3, 2);
    await state.flushGameplayProgress();
    expect(state.activeGameplay, isNull);
    await state.init();
    expect(state.activeGameplay, isNull);
  });

  testWidgets('gameplay mistakes determine stars and the completion reward',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'stageStars': jsonEncode({
        for (var planetId = 1; planetId <= 3; planetId++)
          for (var stage = 1; stage <= 15; stage++) '${planetId}_$stage': 3,
      }),
    });
    final state = GameState.instance;
    await state.init();
    expect(state.activeGameplay, isNull);
    final soundEnabled = FeedbackService.soundEnabled;
    final vibrationEnabled = FeedbackService.vibrationEnabled;
    addTearDown(() {
      FeedbackService.soundEnabled = soundEnabled;
      FeedbackService.vibrationEnabled = vibrationEnabled;
    });
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: GameplayScreen(planet: kPlanets[3], stage: 1),
      ),
    );
    await tester.pumpAndSettle();

    for (final wrongAnswer in [5, 8, 9]) {
      await tester.tap(find.byKey(ValueKey('math-choice-$wrongAnswer')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(state.activeGameplay?['mistakes'], 3);
    await tester.tap(find.byKey(const ValueKey('math-choice-6')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('math-choice-9')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('math-choice-20')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(state.stageStars['4_1'], 2);
    expect(state.coins, 90);
    expect(state.gems, 5);
    expect(find.text('Total mistakes: 4'), findsOneWidget);
    expect(
      find.text('Good Job! You did well. Keep improving your performance!'),
      findsOneWidget,
    );
    expect(find.textContaining('+90 Coins'), findsOneWidget);
    await tester.runAsync(state.flushGameplayProgress);
  });

  testWidgets('startup offers resume and returns directly to saved gameplay',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();
    final oldSoundEnabled = FeedbackService.soundEnabled;
    final oldVibrationEnabled = FeedbackService.vibrationEnabled;
    addTearDown(() {
      FeedbackService.soundEnabled = oldSoundEnabled;
      FeedbackService.vibrationEnabled = oldVibrationEnabled;
    });
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;
    await state.saveGameplayProgress({
      'planetId': 1,
      'stage': 1,
      'mistakes': 2,
      'attempts': 3,
      'hintUses': 1,
      'elapsedMilliseconds': 12000,
      'completionProcessed': false,
      'puzzleState': {
        'slots': [0, null, null, null],
        'completed': false,
      },
    });
    await tester.pumpWidget(const MaterialApp(home: MainHubScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Resume Game'), findsOneWidget);
    final resumeFrame = find
        .ancestor(
          of: find.text('Resume Game'),
          matching: find.byType(Container),
        )
        .first;
    expect(tester.getSize(resumeFrame).height, lessThan(600 * 0.86));
    final newGameButton = find
        .ancestor(
          of: find.text('New Game'),
          matching: find.byType(AnimatedContainer),
        )
        .first;
    final resumeButton = find
        .ancestor(
          of: find.text('Resume'),
          matching: find.byType(AnimatedContainer),
        )
        .first;
    expect(
      tester.getSize(newGameButton).width,
      greaterThan(tester.getSize(resumeButton).width),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Earth Planet'), findsOneWidget);
    expect(state.activeGameplay?['planetId'], 1);
    expect(state.activeGameplay?['stage'], 1);
    expect(state.activeGameplay?['mistakes'], 2);
    expect(state.activeGameplay?['attempts'], 3);
    expect(find.byKey(const ValueKey('earth-board-piece-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('earth-piece-0')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.runAsync(state.flushGameplayProgress);
  });

  testWidgets('settings modal fits its content height', (tester) async {
    tester.view.physicalSize = const Size(800, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showHubModal(context, const SettingsModal()),
              child: const Text('Open settings'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();

    final settingsFrame = find
        .ancestor(
          of: find.text('Game Settings'),
          matching: find.byType(Container),
        )
        .first;
    expect(tester.getSize(settingsFrame).height, lessThan(800 * 0.84));
    expect(tester.getSize(settingsFrame).width, lessThan(800 * 0.84));
    expect(tester.takeException(), isNull);
  });
}
