import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/eight_planet_screen.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/screens/level_map_screen.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/arcade_button.dart';

void main() {
  test('the eight-planet route unlocks each next planet after 15 clears',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    expect(state.isPlanetUnlocked(1), isTrue);
    for (final planet in kPlanets.skip(1)) {
      expect(state.isPlanetUnlocked(planet.id), isFalse);
    }

    expect(state.getPlanetLevelCount(1), 15);
    expect(state.isStageUnlocked(1, 9), isFalse);
    for (var stage = 1; stage < 15; stage++) {
      await state.recordStageWin(1, stage, 3);
      expect(state.isPlanetUnlocked(2), isFalse);
    }
    expect(state.getPlanetCompletedStages(1), 14);
    expect(state.isStageUnlocked(1, 15), isTrue);
    expect(state.isStageUnlocked(1, 16), isFalse);
    await state.recordStageWin(1, 15, 3);
    expect(state.isPlanetUnlocked(2), isTrue);
    expect(state.isPlanetUnlocked(3), isFalse);
    expect(state.nextPlanetAfter(1)?.id, 2);
    expect(state.isStageUnlocked(1, 16), isTrue);
    expect(state.getPlanetLevelCount(1), 16);

    final coinsAfterFirstClear = state.coins;
    final gemsAfterFirstClear = state.gems;
    final progressAfterFirstClear = state.levelProgress;
    await state.recordStageWin(1, 1, 3);
    expect(state.coins, coinsAfterFirstClear);
    expect(state.gems, gemsAfterFirstClear);
    expect(state.levelProgress, progressAfterFirstClear);

    await state.init();
    expect(state.isPlanetUnlocked(2), isTrue);
    expect(state.isPlanetUnlocked(3), isFalse);
    expect(state.getPlanetCompletedStages(1), 15);
    expect(state.getPlanetLevelCount(1), 16);

    for (var planetId = 2; planetId <= 7; planetId++) {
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

  test('Mars remains playable and saves independent clears beyond Level 15',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    for (var stage = 1; stage <= 15; stage++) {
      await state.recordStageWin(1, stage, 3);
    }
    expect(state.isPlanetUnlocked(2), isTrue);

    for (var stage = 1; stage < 15; stage++) {
      await state.recordStageWin(2, stage, 3);
    }
    expect(state.getPlanetCompletedStages(2), 14);
    expect(state.isPlanetUnlocked(3), isFalse);
    expect(state.isStageUnlocked(2, 15), isTrue);
    expect(state.isStageUnlocked(2, 16), isFalse);

    await state.recordStageWin(2, 15, 3);
    expect(state.isPlanetUnlocked(3), isTrue);
    expect(state.isStageUnlocked(2, 16), isTrue);

    for (var stage = 16; stage <= 100; stage++) {
      await state.recordStageWin(2, stage, 3);
    }
    await state.init();

    expect(state.getPlanetCompletedStages(2), 100);
    expect(state.stageStars['2_100'], 3);
    expect(state.isStageUnlocked(2, 101), true);
    expect(state.isPlanetUnlocked(3), isTrue);
  });

  test('Mars requires Levels 1 through 15 and persists the one-time reward',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    for (var stage = 1; stage <= 15; stage++) {
      await state.recordStageWin(1, stage, 3);
    }
    for (var stage = 16; stage <= 30; stage++) {
      await state.recordStageWin(2, stage, 3);
    }
    expect(state.isPlanetUnlocked(3), isFalse);
    expect(await state.claimMarsLevel15MilestoneReward(), isFalse);

    for (var stage = 1; stage <= 14; stage++) {
      await state.recordStageWin(2, stage, 3);
      expect(state.isPlanetUnlocked(3), isFalse);
    }
    await state.recordStageWin(2, 15, 3);
    expect(state.isPlanetUnlocked(3), isTrue);
    expect(state.nextPlanetAfter(2)?.id, 3);

    final coinsBeforeReward = state.coins;
    expect(await state.claimMarsLevel15MilestoneReward(), isTrue);
    expect(state.coins, coinsBeforeReward + kMarsLevel15MilestoneRewardCoins);
    expect(await state.claimMarsLevel15MilestoneReward(), isFalse);
    final coinsAfterReward = state.coins;

    await state.init();
    expect(state.isPlanetUnlocked(3), isTrue);
    expect(state.claimedRewards, contains(kMarsLevel15MilestoneRewardId));
    expect(state.coins, coinsAfterReward);
    expect(await state.claimMarsLevel15MilestoneReward(), isFalse);
    expect(state.coins, coinsAfterReward);
  });

  test('Mars puzzle configurations are saved and restored unchanged', () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    const configuration = '{"levelId":"mars-level-100","pieces":100}';
    await state.saveMarsLevelConfiguration(100, configuration);
    expect(state.marsLevelConfigurations[100], configuration);

    await state.init();
    expect(state.marsLevelConfigurations[100], configuration);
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

  testWidgets('Mars Level 15 grants milestone, unlocks a planet, and continues',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'stageStars': jsonEncode({
        for (var stage = 1; stage <= 15; stage++) '1_$stage': 3,
        for (var stage = 1; stage <= 14; stage++) '2_$stage': 3,
      }),
    });
    final state = GameState.instance;
    await state.init();
    final coinsBeforeLevel15 = state.coins;
    final oldSoundEnabled = FeedbackService.soundEnabled;
    final oldVibrationEnabled = FeedbackService.vibrationEnabled;
    addTearDown(() {
      FeedbackService.soundEnabled = oldSoundEnabled;
      FeedbackService.vibrationEnabled = oldVibrationEnabled;
    });
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;

    int? openedPlanetId;
    await tester.pumpWidget(
      MaterialApp(
        home: GameplayScreen(
          planet: kPlanets[1],
          stage: 15,
          onNextPlanet: (planet) => openedPlanetId = planet.id,
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (var piece = 0; piece < 15; piece++) {
      final source = find.byKey(ValueKey('mars-piece-$piece'));
      final target = find.byKey(ValueKey('mars-slot-$piece'));
      await tester.ensureVisible(source);
      await tester.ensureVisible(target);
      final sourceCenter = tester.getCenter(source);
      final targetCenter = tester.getCenter(target);
      await tester.dragFrom(sourceCenter, targetCenter - sourceCenter);
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(state.stageStars['2_15'], 3);
    expect(state.isPlanetUnlocked(3), isTrue);
    expect(state.coins, coinsBeforeLevel15 + 120);
    expect(
        state.claimedRewards, isNot(contains(kMarsLevel15MilestoneRewardId)));
    expect(state.marsLevelConfigurations, contains(15));
    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);
    expect(find.textContaining('1,500 COINS'), findsOneWidget);
    expect(find.text('OPEN ICE PLANET  ▶'), findsOneWidget);
    expect(find.text('CONTINUE MARS  ▶'), findsOneWidget);

    await tester.tap(find.textContaining('COLLECT REWARD'));
    await tester.pumpAndSettle();
    expect(
      state.coins,
      coinsBeforeLevel15 + 120 + kMarsLevel15MilestoneRewardCoins,
    );
    expect(state.claimedRewards, contains(kMarsLevel15MilestoneRewardId));

    await tester.tap(find.text('OPEN ICE PLANET  ▶'));
    await tester.pump();
    expect(openedPlanetId, 3);

    final awardedCoins = state.coins;
    await state.init();
    expect(state.isPlanetUnlocked(3), isTrue);
    expect(state.coins, awardedCoins);
    expect(await state.claimMarsLevel15MilestoneReward(), isFalse);
    expect(state.coins, awardedCoins);
  });

  testWidgets('locked planets cannot be entered from maps or gameplay routes',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await GameState.instance.init();
    final mars = kPlanets[1];

    await tester.pumpWidget(
      MaterialApp(home: LevelMapScreen(planet: mars)),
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
      MaterialApp(home: GameplayScreen(planet: mars, stage: 1)),
    );
    await tester.pump();
    expect(find.text('Mars is locked'), findsOneWidget);
    expect(find.byType(LevelMapScreen), findsNothing);

    for (var stage = 1; stage <= 15; stage++) {
      await GameState.instance.recordStageWin(1, stage, 3);
    }

    await tester.pumpWidget(
      MaterialApp(home: LevelMapScreen(planet: mars)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text('LEVEL 1'),
        matching: find.byType(ArcadeButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('MARS PLANET'), findsOneWidget);

    expect(GameState.instance.stageStars['2_1'], isNull);
    expect(GameState.instance.isStageUnlocked(2, 2), isFalse);
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('direct-level-two'),
        home: GameplayScreen(planet: mars, stage: 2),
      ),
    );
    await tester.pump();
    expect(find.text('Level 2 is locked'), findsOneWidget);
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
    await tester.tap(find.text('2. Mars'));
    await tester.pump();
    expect(find.byType(LevelMapScreen), findsNothing);
    expect(
      find.textContaining('Complete all 15 levels on the previous planet'),
      findsOneWidget,
    );
  });

  testWidgets('opening Earth levels does not record a clear', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'stageStars': jsonEncode({
        for (var stage = 1; stage <= 8; stage++) '1_$stage': 3,
      }),
    });

    await GameState.instance.init();
    await tester.pumpWidget(
      MaterialApp(home: LevelMapScreen(planet: kPlanets.first)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('LEVEL 9'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    final levelNineButton = find.ancestor(
      of: find.text('LEVEL 9'),
      matching: find.byType(ArcadeButton),
    );
    await tester.ensureVisible(levelNineButton);
    await tester.pumpAndSettle();
    await tester.tap(levelNineButton);
    await tester.pumpAndSettle();

    expect(find.text('EARTH • LEVEL 9: Jungle Deer'), findsOneWidget);
    expect(GameState.instance.getPlanetCompletedStages(1), 8);
    expect(GameState.instance.isPlanetUnlocked(2), isFalse);
  });

  testWidgets('Mars map lazily reaches playable Level 100 and beyond',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'stageStars': jsonEncode({
        for (var stage = 1; stage <= 15; stage++) '1_$stage': 3,
        for (var stage = 1; stage <= 99; stage++) '2_$stage': 3,
      }),
    });
    await GameState.instance.init();
    expect(GameState.instance.isPlanetUnlocked(2), isTrue);
    expect(GameState.instance.isStageUnlocked(2, 100), isTrue);
    await tester.pumpWidget(
      MaterialApp(home: LevelMapScreen(planet: kPlanets[1])),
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
    expect(
      find.byKey(const ValueKey('mars-board-mars-level-100')),
      findsOneWidget,
    );
    final board = find.byKey(const ValueKey('mars-board-mars-level-100'));
    final boardScroll =
        find.descendant(of: board, matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('mars-slot-99')),
      100,
      scrollable: boardScroll,
      maxScrolls: 30,
    );
    expect(find.byKey(const ValueKey('mars-slot-99')), findsOneWidget);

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

    await GameState.instance.recordStageWin(2, 100, 3);
    expect(GameState.instance.isStageUnlocked(2, 101), isTrue);
    await tester.pumpAndSettle();
    final level101 = find.ancestor(
      of: find.text('LEVEL 101'),
      matching: find.byType(ArcadeButton),
    );
    await tester.tap(level101);
    await tester.pumpAndSettle();
    expect(find.textContaining('Level 101'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('mars-board-mars-level-101')),
      findsOneWidget,
    );
  });

  testWidgets(
      'finishing Earth level 8 advances to level 9 without unlocking Mars',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'stageStars': jsonEncode({
        for (var stage = 1; stage <= 7; stage++) '1_$stage': 3,
      }),
    });
    await GameState.instance.init();
    final oldSoundEnabled = FeedbackService.soundEnabled;
    final oldVibrationEnabled = FeedbackService.vibrationEnabled;
    addTearDown(() {
      FeedbackService.soundEnabled = oldSoundEnabled;
      FeedbackService.vibrationEnabled = oldVibrationEnabled;
    });
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;
    await tester.pumpWidget(
      MaterialApp(home: LevelMapScreen(planet: kPlanets.first)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('LEVEL 8'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(
      find.ancestor(
        of: find.text('LEVEL 8'),
        matching: find.byType(ArcadeButton),
      ),
    );
    await tester.pumpAndSettle();

    final trayKey = find.byKey(const ValueKey('earth-picture-piece-tray'));
    final trayScrollable =
        find.descendant(of: trayKey, matching: find.byType(Scrollable)).first;
    final trayPosition = tester.state<ScrollableState>(trayScrollable).position;
    for (final piece in List.generate(30, (index) => index)) {
      final pieceFinder = find.byKey(ValueKey('earth-piece-$piece'));
      trayPosition.jumpTo(0);
      await tester.pumpAndSettle();
      for (var attempt = 1;
          pieceFinder.evaluate().isEmpty && attempt <= 20;
          attempt++) {
        trayPosition.jumpTo(trayPosition.maxScrollExtent * attempt / 20);
        await tester.pumpAndSettle();
      }
      expect(pieceFinder, findsOneWidget, reason: 'Earth piece $piece');
      await tester.ensureVisible(pieceFinder);
      await tester.pumpAndSettle();
      final source = tester.getCenter(pieceFinder);
      final target = tester.getCenter(
        find.byKey(ValueKey('earth-slot-$piece')),
      );
      await _longPressDragFrom(tester, source, target);
    }

    await tester.idle();
    await tester.pump(const Duration(milliseconds: 1700));
    expect(GameState.instance.stageStars['1_8'], 3);
    expect(GameState.instance.isPlanetUnlocked(2), isFalse);
    expect(find.text('NEXT LEVEL  ▶'), findsOneWidget);

    await tester.tap(find.text('NEXT LEVEL  ▶'));
    await tester.pumpAndSettle();
    expect(find.text('EARTH • LEVEL 9: Jungle Deer'), findsOneWidget);
  });
}

Future<void> _longPressDragFrom(
  WidgetTester tester,
  Offset source,
  Offset target,
) async {
  final gesture = await tester.startGesture(source);
  await tester.pump(const Duration(milliseconds: 300));
  await gesture.moveTo(target);
  await tester.pump();
  await gesture.up();
  await tester.pump();
}
