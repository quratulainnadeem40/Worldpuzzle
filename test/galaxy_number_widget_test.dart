import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/puzzle/galaxy_number_widget.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  test('Galaxy keeps its original opening levels and varies later rules', () {
    final firstLevel = galaxySequenceForStage(1);
    expect(firstLevel.sequence, [2, 4, 6]);
    expect(firstLevel.answer, 8);

    final levels =
        [9, 10, 11, 12, 100, 1000].map(galaxySequenceForStage).toList();
    final patterns = levels.map((level) => level.sequence.join(',')).toSet();
    expect(patterns, hasLength(levels.length));

    for (final level in levels) {
      expect(level.options, hasLength(4));
      expect(level.options.toSet(), hasLength(4));
      expect(level.options, contains(level.answer));
    }
  });

  testWidgets('a high Galaxy level accepts its generated answer',
      (tester) async {
    var solved = false;
    final level = galaxySequenceForStage(100);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GalaxyNumberWidget(
            stage: 100,
            hintTrigger: 0,
            onSolved: () => solved = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('${level.answer}').last);
    expect(solved, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'hints and answer validation work across authored and generated levels',
      (tester) async {
    final stages = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 100, 1000];
    for (final stage in stages) {
      final level = galaxySequenceForStage(stage);
      var solvedCount = 0;
      var mistakeCount = 0;
      Map<String, dynamic>? savedState;
      final key = ValueKey('galaxy-stage-$stage');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GalaxyNumberWidget(
              key: key,
              stage: stage,
              hintTrigger: 0,
              onSolved: () => solvedCount++,
              onMistake: () => mistakeCount++,
              onStateChanged: (state) => savedState = state,
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GalaxyNumberWidget(
              key: key,
              stage: stage,
              hintTrigger: 1,
              onSolved: () => solvedCount++,
              onMistake: () => mistakeCount++,
              onStateChanged: (state) => savedState = state,
            ),
          ),
        ),
      );
      expect(find.byIcon(Icons.lightbulb_rounded), findsOneWidget);

      final wrongAnswer =
          level.options.firstWhere((option) => option != level.answer);
      await tester.tap(find.text('$wrongAnswer').last);
      await tester.pump();
      expect(mistakeCount, 1);
      expect(solvedCount, 0);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GalaxyNumberWidget(
              key: key,
              stage: stage,
              hintTrigger: 2,
              onSolved: () => solvedCount++,
              onMistake: () => mistakeCount++,
              onStateChanged: (state) => savedState = state,
            ),
          ),
        ),
      );
      expect(find.byIcon(Icons.lightbulb_rounded), findsOneWidget);
      await tester.tap(find.text('${level.answer}').last);
      await tester.pump();

      expect(solvedCount, 1);
      expect(mistakeCount, 1);
      expect(savedState, {'picked': level.answer, 'completed': true});
      await tester.tap(find.text('$wrongAnswer').last);
      await tester.pump();
      expect(solvedCount, 1);
      expect(mistakeCount, 1);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Galaxy screen connects hints, reset, rewards, and progression',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();
    for (var planetId = 1; planetId < 7; planetId++) {
      for (var stage = 1; stage <= 15; stage++) {
        state.stageStars['${planetId}_$stage'] = 3;
      }
    }
    state.coins = 100;
    state.gems = 37;

    final oldSoundEnabled = FeedbackService.soundEnabled;
    final oldVibrationEnabled = FeedbackService.vibrationEnabled;
    addTearDown(() {
      FeedbackService.soundEnabled = oldSoundEnabled;
      FeedbackService.vibrationEnabled = oldVibrationEnabled;
    });
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;

    await tester.pumpWidget(
      MaterialApp(home: GameplayScreen(planet: kPlanets[6], stage: 1)),
    );
    await tester.pump();

    expect(find.byIcon(Icons.diamond_rounded), findsOneWidget);
    expect(find.text('37'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);

    for (var hints = 3; hints > 0; hints--) {
      await tester.tap(find.text('Hint ($hints)'));
      await tester.pumpAndSettle();
      expect(find.text('Hint (${hints - 1})'), findsOneWidget);
    }
    expect(state.coins, 100);
    await tester.tap(find.text('BUY • 50'));
    await tester.pumpAndSettle();
    expect(state.coins, 50);
    await tester.tap(find.text('BUY • 50'));
    await tester.pumpAndSettle();
    expect(state.coins, 0);
    await tester.tap(find.text('BUY • 50'));
    await tester.pump();
    expect(find.textContaining('Insufficient coins!'), findsOneWidget);
    expect(state.coins, 0);
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Hint (3)'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
    expect(state.coins, 0);
    final coinsBeforeLevel = state.coins;

    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(
        find.textContaining('Solve the current puzzle first'), findsOneWidget);
    expect(state.stageStars.containsKey('7_1'), isFalse);
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();

    final level = galaxySequenceForStage(1);
    await tester.tap(find.text('${level.answer}').last);
    await tester.pumpAndSettle();
    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);
    expect(state.stageStars['7_1'], 3);
    expect(state.coins, coinsBeforeLevel + 120);
    expect(state.gems, 47);
    expect(find.text('47'), findsOneWidget);
    expect(find.textContaining('+10 Diamonds'), findsOneWidget);

    await tester.ensureVisible(find.text('NEXT LEVEL  ▶'));
    await tester.tap(find.text('NEXT LEVEL  ▶'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Level 2'), findsOneWidget);
    expect(state.activeGameplay?['stage'], 2);
    expect(tester.takeException(), isNull);
    await tester.runAsync(state.flushGameplayProgress);
  });
}
