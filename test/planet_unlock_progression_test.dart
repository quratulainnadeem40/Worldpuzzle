import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/eight_planet_screen.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/screens/level_map_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

void main() {
  test(
      'Block Blast, TeaTilt & Color Block Jam are unlocked Day 1; planets 4..8 unlock after 15 clears',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    expect(state.isPlanetUnlocked(kBlockBlastGameId), isTrue);
    expect(state.isPlanetUnlocked(kTeaTiltGameId), isTrue);
    expect(state.isPlanetUnlocked(kColorBlockJamGameId), isTrue);
    expect(state.isPlanetUnlocked(kFirstPuzzlePlanetId), isTrue);
    for (final planet in kPlanets.where((p) => p.id > kFirstPuzzlePlanetId)) {
      expect(state.isPlanetUnlocked(planet.id), isFalse);
    }

    expect(state.getPlanetLevelCount(4), 15);
    expect(state.isStageUnlocked(4, 9), isFalse);
    for (var stage = 1; stage < 15; stage++) {
      await state.recordStageWin(4, stage, 3);
      expect(state.isPlanetUnlocked(5), isFalse);
    }
    expect(state.getPlanetCompletedStages(4), 14);
    expect(state.isStageUnlocked(4, 15), isTrue);
    expect(state.isStageUnlocked(4, 16), isFalse);
    await state.recordStageWin(4, 15, 3);
    expect(state.isPlanetUnlocked(5), isTrue);
    expect(state.isPlanetUnlocked(6), isFalse);
    expect(state.nextPlanetAfter(4)?.id, 5);
    expect(state.isStageUnlocked(4, 16), isTrue);
    expect(state.getPlanetLevelCount(4), 16);

    final coinsAfterFirstClear = state.coins;
    final gemsAfterFirstClear = state.gems;
    final progressAfterFirstClear = state.levelProgress;
    await state.recordStageWin(4, 1, 3);
    expect(state.coins, coinsAfterFirstClear);
    expect(state.gems, gemsAfterFirstClear);
    expect(state.levelProgress, progressAfterFirstClear);

    await state.init();
    expect(state.isPlanetUnlocked(5), isTrue);
    expect(state.isPlanetUnlocked(6), isFalse);
    expect(state.getPlanetCompletedStages(4), 15);
    expect(state.getPlanetLevelCount(4), 16);

    for (var planetId = 5; planetId <= 7; planetId++) {
      final requiredClears = planetUnlockRequirement(planetId);
      for (var stage = 1; stage < requiredClears; stage++) {
        await state.recordStageWin(planetId, stage, 3);
        expect(state.isPlanetUnlocked(planetId + 1), isFalse);
      }
      await state.recordStageWin(planetId, requiredClears, 3);
      expect(state.isPlanetUnlocked(planetId + 1), isTrue);
      expect(state.nextPlanetAfter(planetId)?.id, planetId + 1);
    }
    expect(state.isPlanetUnlocked(8), isTrue);
    expect(state.nextPlanetAfter(7)?.id, 8);
    expect(state.getPlanetCompletedStages(7), 15);
    expect(state.isStageUnlocked(7, 16), isTrue);
    for (var stage = 1; stage <= 15; stage++) {
      await state.recordStageWin(8, stage, 3);
    }
    expect(state.isStageUnlocked(8, 16), isTrue);
    expect(state.nextPlanetAfter(8), isNull);
  });

  test('Desert Planet remains playable and saves independent clears beyond Level 15',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    for (var stage = 1; stage <= 15; stage++) {
      await state.recordStageWin(4, stage, 3);
    }
    expect(state.isPlanetUnlocked(5), isTrue);
    expect(state.isStageUnlocked(4, 16), isTrue);

    for (var stage = 16; stage <= 100; stage++) {
      await state.recordStageWin(4, stage, 3);
    }
    await state.init();

    expect(state.getPlanetCompletedStages(4), 100);
    expect(state.stageStars['4_100'], 3);
    expect(state.isStageUnlocked(4, 101), true);
  });

  test('level configurations and local analytics survive app restarts',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    const configuration = '{"levelId":"4-100","seed":10497000}';
    await state.saveLevelConfiguration(4, 100, configuration);
    await state.recordAnalyticsEvent(
      event: 'level_started',
      planetId: 4,
      stage: 100,
      difficulty: 'HIGHLY CHALLENGING',
    );
    await state.recordAnalyticsEvent(
      event: 'hint_used',
      planetId: 4,
      stage: 100,
      difficulty: 'HIGHLY CHALLENGING',
    );
    await state.recordAnalyticsEvent(
      event: 'level_completed',
      planetId: 4,
      stage: 100,
      difficulty: 'HIGHLY CHALLENGING',
      durationMilliseconds: 42000,
      details: {'attempts': 2, 'hintsUsed': 1, 'stars': 3},
    );

    await state.init();
    expect(state.levelConfiguration(4, 100), configuration);
    expect(state.analyticsEventCounts['level_completed'], 1);
    final completionEvent = state.analyticsEvents.singleWhere(
      (event) => event['event'] == 'level_completed',
    );
    expect(completionEvent['stage'], 100);
    expect(
      (completionEvent['details'] as Map)['hintsUsed'],
      1,
    );
    final summary = state.gameplayAnalyticsSummary(planetId: 4, stage: 100);
    expect(summary['levelsStarted'], 1);
    expect(summary['levelsCompleted'], 1);
    expect(summary['completionRate'], 1.0);
    expect(summary['averageCompletionMilliseconds'], 42000);
    expect(summary['hintsUsed'], 1);
    expect(planetSupportsUnlimitedLevels(6), isTrue);
    expect(planetSupportsUnlimitedLevels(7), isTrue);
    expect(planetSupportsUnlimitedLevels(8), isTrue);
    expect(state.getPlanetLevelCount(6), 15);
  });

  testWidgets('locked planets cannot be entered from maps or gameplay routes',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await GameState.instance.init();
    final magic = kPlanets[4];

    await tester.pumpWidget(
      MaterialApp(home: LevelMapScreen(planet: magic)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text('LEVEL 1'),
        matching: find.byType(ArcadeButton),
      ),
    );
    await tester.pump();
    expect(find.byType(GameplayScreen), findsNothing);
    expect(
      find.textContaining('Complete all 15 levels on the previous planet'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      MaterialApp(home: GameplayScreen(planet: magic, stage: 1)),
    );
    await tester.pump();
    expect(find.text('Magic is locked'), findsOneWidget);
    expect(find.byType(LevelMapScreen), findsNothing);
  });

  testWidgets('planet selection shows a lock and rejects a locked planet tap',
      (tester) async {
    tester.view.physicalSize = const Size(420, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await GameState.instance.init();
    await tester.pumpWidget(const MaterialApp(home: EightPlanetsScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('LOCKED'), findsWidgets);
    await tester.tap(find.text('5. Magic'));
    await tester.pump();
    expect(find.byType(LevelMapScreen), findsNothing);
    expect(
      find.textContaining('Complete all 15 levels on the previous planet'),
      findsOneWidget,
    );
  });

  testWidgets('Desert Planet map lazily reaches playable Level 100 and beyond',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'stageStars': jsonEncode({
        for (var stage = 1; stage <= 99; stage++) '4_$stage': 3,
      }),
    });
    await GameState.instance.init();
    expect(GameState.instance.isPlanetUnlocked(4), isTrue);
    expect(GameState.instance.isStageUnlocked(4, 100), isTrue);
    await tester.pumpWidget(
      MaterialApp(home: LevelMapScreen(planet: kPlanets[3])),
    );
    await tester.pumpAndSettle();
    final mapScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('LEVEL 100'),
      240,
      scrollable: mapScroll,
      maxScrolls: 60,
    );
    final level100 = find.ancestor(
      of: find.text('LEVEL 100'),
      matching: find.byType(ArcadeButton),
    );
    await tester.ensureVisible(level100);
    await tester.pumpAndSettle();
    await tester.tap(level100);
    await tester.pumpAndSettle();

    expect(find.byType(GameplayScreen), findsOneWidget);
    expect(find.textContaining('Level 100'), findsOneWidget);

    Navigator.of(tester.element(find.byType(GameplayScreen))).pop();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('LEVEL 101'),
      240,
      scrollable: mapScroll,
      maxScrolls: 5,
    );
    expect(find.text('LEVEL 101'), findsOneWidget);
    expect(find.text('LOCKED'), findsWidgets);

    await GameState.instance.recordStageWin(4, 100, 3);
    expect(GameState.instance.isStageUnlocked(4, 101), isTrue);
    await tester.pumpAndSettle();
    final level101 = find.ancestor(
      of: find.text('LEVEL 101'),
      matching: find.byType(ArcadeButton),
    );
    await tester.tap(level101);
    await tester.pumpAndSettle();
    expect(find.textContaining('Level 101'), findsOneWidget);
  });
}
