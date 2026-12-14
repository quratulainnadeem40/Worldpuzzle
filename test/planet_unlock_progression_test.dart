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
  test('Earth unlocks the next planet after 15 clears; other planets need 8',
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

    for (var planetId = 2; planetId < 8; planetId++) {
      for (var stage = 1; stage <= 7; stage++) {
        await state.recordStageWin(planetId, stage, 3);
        expect(state.isPlanetUnlocked(planetId + 1), isFalse);
      }
      await state.recordStageWin(planetId, 8, 3);
      expect(state.isPlanetUnlocked(planetId + 1), isTrue);
      expect(state.nextPlanetAfter(planetId)?.id, planetId + 1);
    }
    expect(state.isPlanetUnlocked(8), isTrue);
    expect(state.nextPlanetAfter(8), isNull);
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

    expect(find.text('EARTH • LEVEL 9: Nature Discovery 9'), findsOneWidget);
    expect(GameState.instance.getPlanetCompletedStages(1), 8);
    expect(GameState.instance.isPlanetUnlocked(2), isFalse);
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
    for (final piece in List.generate(30, (index) => index)) {
      final pieceFinder = find.byKey(ValueKey('earth-piece-$piece'));
      await tester.drag(trayScrollable, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        pieceFinder,
        80,
        scrollable: trayScrollable,
        maxScrolls: 30,
      );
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
    expect(find.text('EARTH • LEVEL 9: Nature Discovery 9'), findsOneWidget);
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
