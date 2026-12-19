import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/puzzle/magic_symbol_widget.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  test('all eight spell recipes are distinct and use available runes', () {
    expect(kMagicSpellLevels, hasLength(8));
    expect(
      kMagicSpellLevels.map((level) => level.objective).toSet(),
      hasLength(8),
    );

    for (final level in kMagicSpellLevels) {
      expect(level.recipe.toSet(), hasLength(level.recipe.length));
      expect(level.choices.toSet(), hasLength(level.choices.length));
      expect(level.choices, containsAll(level.recipe));
    }

    expect(
      kMagicSpellLevels.map((level) => level.recipe.join(',')).toSet(),
      hasLength(8),
    );
    expect(kMagicSpellLevels.first.recipe, hasLength(2));
    expect(kMagicSpellLevels.last.recipe, hasLength(6));
    expect(kMagicSpellLevels.last.choices, hasLength(12));
  });

  test('generated spell levels remain distinct and valid past Level 100', () {
    final levels = [9, 15, 30, 50, 100, 101]
        .map((stage) => magicLevelForStage(stage))
        .toList();
    expect(levels.map((level) => level.recipe.join(',')).toSet(),
        hasLength(levels.length));
    for (final level in levels) {
      expect(level.choices, containsAll(level.recipe));
      expect(level.choices.toSet(), hasLength(level.choices.length));
      for (final runeId in level.choices) {
        expect(() => magicRuneFor(runeId), returnsNormally);
      }
    }
    expect(levels.last.recipe.length, greaterThan(levels.first.recipe.length));
  });

  testWidgets('wrong rune is gentle; correct runes activate the spell once',
      (tester) async {
    var solveCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MagicSymbolsWidget(
            stage: 1,
            hintTrigger: 0,
            onSolved: () => solveCount++,
          ),
        ),
      ),
    );

    expect(find.text('Activate the Magic Star'), findsOneWidget);
    expect(
        find.text('Tap the rune that matches a faded slot.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('magic-rune-heart')));
    await tester.pump();
    expect(
      find.text('Not quite! Look for the rune that matches the glowing slot.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('magic-rune-star')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('magic-rune-flame')));
    await tester.pump();
    expect(find.text('Star Beacon restored!'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    expect(solveCount, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(solveCount, 1);
  });

  testWidgets('every spell can be completed and hints identify its next rune',
      (tester) async {
    var solveCount = 0;
    final stages = [1, 2, 3, 4, 5, 6, 7, 8, 9, 15, 30, 50, 100, 101];
    for (final stage in stages) {
      final level = magicLevelForStage(stage);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MagicSymbolsWidget(
              key: ValueKey(stage),
              stage: stage,
              hintTrigger: 0,
              onSolved: () => solveCount++,
            ),
          ),
        ),
      );

      expect(find.text(level.objective), findsOneWidget);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MagicSymbolsWidget(
              key: ValueKey(stage),
              stage: stage,
              hintTrigger: 1,
              onSolved: () => solveCount++,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.text('Try the glowing rune for the next empty slot.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('magic-slot-1')),
        findsOneWidget,
      );
      for (final runeId in level.recipe) {
        await tester.tap(find.byKey(ValueKey('magic-rune-$runeId')));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 900));
      expect(solveCount, stages.indexOf(stage) + 1);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('generated levels do not display a fixed eight-level total',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MagicSymbolsWidget(
            stage: 9,
            hintTrigger: 0,
            onSolved: () {},
          ),
        ),
      ),
    );

    expect(find.text('LEVEL 9'), findsOneWidget);
    expect(find.text('LEVEL 9/8'), findsNothing);
  });

  testWidgets(
      'restored activated spell completes and awards its first-clear reward',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();
    for (var planetId = 1; planetId < 5; planetId++) {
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

    await state.saveGameplayProgress({
      'planetId': 5,
      'stage': 1,
      'mistakes': 0,
      'attempts': 1,
      'hintUses': 0,
      'freeHintsLeft': kFreeHintsPerGame,
      'elapsedMilliseconds': 1000,
      'completionProcessed': false,
      'puzzleState': {
        'placedRunes': ['star', 'flame'],
        'spellActivated': true,
      },
    });
    await tester.pumpWidget(
      MaterialApp(home: GameplayScreen(planet: kPlanets[4], stage: 1)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);
    expect(state.stageStars['5_1'], 3);
    expect(state.coins, 120);
    expect(state.gems, 10);
    expect(tester.takeException(), isNull);
    await tester.runAsync(state.flushGameplayProgress);
  });

  testWidgets('Magic rune layout stays within representative screens',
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
                child: MagicSymbolsWidget(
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
          reason: 'Level $stage at ${size.width}x${size.height}',
        );
      }
    }
  });
}
