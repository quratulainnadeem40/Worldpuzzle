import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/puzzle/math_puzzle_widget.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

void main() {
  test('math challenges progress from multiplication to mixed operations', () {
    expect(kMathChallengeLevels, hasLength(8));
    expect(kMathChallengeLevels.map((level) => level.length),
        [2, 3, 3, 3, 3, 4, 4, 5]);

    final firstExpressions =
        kMathChallengeLevels.map((level) => level.first.expression).toList();
    expect(firstExpressions.first, '2 × 3');
    expect(firstExpressions[1], '8 × 7');
    expect(firstExpressions[2], '3 × 4 + 2');
    expect(firstExpressions[3], '4 + 3 × 5');
    expect(firstExpressions.last, '(36 ÷ 6 + 5) × 4 − 7');

    for (final level in kMathChallengeLevels) {
      for (final question in level) {
        expect(question.choices.toSet(), hasLength(4));
        expect(question.distractors, isNot(contains(question.answer)));
      }
    }

    expect(kMathChallengeLevels[0][0].answer, 6);
    expect(kMathChallengeLevels[1][1].answer, 108);
    expect(kMathChallengeLevels[2][1].answer, 22);
    expect(kMathChallengeLevels[3][0].answer, 19);
    expect(kMathChallengeLevels[4][1].answer, 171);
    expect(kMathChallengeLevels[5][0].answer, 84);
    expect(kMathChallengeLevels[6][2].answer, 51);
    expect(kMathChallengeLevels[7][3].answer, 128);
  });

  test('generated stages keep unique solvable equations beyond Level 100', () {
    final stages = [9, 15, 30, 50, 100, 101];
    final levels = stages.map(mathQuestionsForStage).toList();
    final expressions = [
      for (final level in levels)
        for (final question in level) question.expression,
    ];

    expect(expressions.toSet(), hasLength(expressions.length));
    for (final questions in levels) {
      for (final question in questions) {
        expect(question.choices.toSet(), hasLength(4));
        expect(question.choices, contains(question.answer));
      }
    }
    expect(levels.last.length, greaterThan(levels.first.length));
  });

  testWidgets('each challenge advances through all questions before solving',
      (tester) async {
    var solveCount = 0;

    for (var stage = 1; stage <= kMathChallengeLevels.length; stage++) {
      final questions = kMathChallengeLevels[stage - 1];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathPuzzleWidget(
              key: ValueKey(stage),
              stage: stage,
              hintTrigger: 0,
              onSolved: () => solveCount++,
            ),
          ),
        ),
      );

      for (var index = 0; index < questions.length; index++) {
        final question = questions[index];
        expect(find.text('${question.expression} = ?'), findsOneWidget);
        expect(
          find.text('QUESTION ${index + 1} OF ${questions.length}'),
          findsOneWidget,
        );
        expect(find.byKey(ValueKey('math-choice-${question.answer}')),
            findsOneWidget);

        await tester.tap(
          find.byKey(ValueKey('math-choice-${question.answer}')),
        );
        await tester.pump();

        if (index < questions.length - 1) {
          expect(solveCount, stage - 1);
        } else {
          expect(solveCount, stage);
        }
      }

      await tester.tap(
        find.byKey(ValueKey('math-choice-${questions.last.answer}')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(solveCount, stage);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('wrong answers remain retryable and hints mark the right choice',
      (tester) async {
    final question = kMathChallengeLevels.first.first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathPuzzleWidget(
            stage: 1,
            hintTrigger: 0,
            onSolved: () {},
          ),
        ),
      ),
    );

    await tester.tap(
      find.byKey(ValueKey('math-choice-${question.distractors.first}')),
    );
    await tester.pump();
    final wrongAnswerButton = tester.widget<ArcadeButton>(
      find
          .ancestor(
            of: find.byKey(
              ValueKey('math-choice-${question.distractors.first}'),
            ),
            matching: find.byType(ArcadeButton),
          )
          .first,
    );
    expect(wrongAnswerButton.gradient.first, const Color(0xFFEF4444));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathPuzzleWidget(
            stage: 1,
            hintTrigger: 1,
            onSolved: () {},
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.lightbulb_rounded), findsOneWidget);
    expect(
        find.byKey(ValueKey('math-choice-${question.answer}')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('math challenge fits narrow, standard, and landscape layouts',
      (tester) async {
    const sizes = [Size(320, 568), Size(393, 852), Size(640, 360)];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MathPuzzleWidget(
              stage: 8,
              hintTrigger: 0,
              onSolved: _ignoreSolve,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: 'At $size');
    }
  });

  testWidgets('Desert gameplay HUD shows coin and gem balances',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await GameState.instance.init();
    await GameState.instance.resetAllProgress();
    for (var planetId = 1; planetId <= 3; planetId++) {
      for (var stage = 1; stage <= 15; stage++) {
        GameState.instance.stageStars['${planetId}_$stage'] = 3;
      }
    }
    GameState.instance.notifyStateChanged();

    await tester.pumpWidget(
      MaterialApp(
        home: GameplayScreen(
          planet: kPlanets[3],
          stage: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.diamond_rounded), findsWidgets);
    expect(find.byIcon(Icons.monetization_on_rounded), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

void _ignoreSolve() {}
