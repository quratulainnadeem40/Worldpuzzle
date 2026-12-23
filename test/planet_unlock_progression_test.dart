import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/eight_planet_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  test(
      'Hub has exactly 6 trending game slots and all 6 are unlocked Day 1',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();

    expect(kPlanets, hasLength(6));
    expect(kLastProgressionPlanetId, 6);
    expect(kPlanets.every((p) => p.isStandaloneGame), isTrue);

    expect(state.isPlanetUnlocked(kBlockBlastGameId), isTrue);
    expect(state.isPlanetUnlocked(kTeaTiltGameId), isTrue);
    expect(state.isPlanetUnlocked(kColorBlockJamGameId), isTrue);
    expect(state.isPlanetUnlocked(kWaterSortGameId), isTrue);
    expect(state.isPlanetUnlocked(kWordSearchGameId), isTrue);
    expect(state.isPlanetUnlocked(kGame2048Id), isTrue);
    expect(state.nextPlanetAfter(6), isNull);

    await state.recordStageWin(1, 1, 3);
    expect(state.coins, greaterThan(0));
    final coinsAfterFirstClear = state.coins;
    await state.recordStageWin(1, 1, 3);
    expect(state.coins, coinsAfterFirstClear);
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
    expect(planetSupportsUnlimitedLevels(6), isFalse);
  });

  testWidgets('All Games shows only the 6 game slots without Galaxy or Crystal',
      (tester) async {
    tester.view.physicalSize = const Size(420, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await GameState.instance.init();
    await tester.pumpWidget(const MaterialApp(home: EightPlanetsScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('1. Block Blast'), findsOneWidget);
    expect(find.text('6. 2048'), findsOneWidget);
    expect(find.textContaining('Galaxy'), findsNothing);
    expect(find.textContaining('Crystal'), findsNothing);
    expect(find.text('LOCKED'), findsNothing);
  });
}
