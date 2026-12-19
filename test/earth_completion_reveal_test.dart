import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/game_play_screen.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  testWidgets('Earth shows its assembled picture before the completion dialog',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'hints': 4,
      'coins': 50,
      'gems': 0,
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
      MaterialApp(
        home: GameplayScreen(planet: kPlanets.first, stage: 1),
      ),
    );
    await tester.pumpAndSettle();

    for (var hint = 0; hint < 3; hint++) {
      await tester.tap(find.textContaining('Hint'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.textContaining('BUY'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    await tester.pump();

    final state = GameState.instance;
    expect(state.stageStars['1_1'], 3);
    expect(state.coins, 120);
    expect(state.gems, 10);
    expect(find.text('4/4'), findsOneWidget);
    expect(find.text('LEVEL COMPLETED!'), findsNothing);
    expect(find.byIcon(Icons.diamond_rounded), findsWidgets);

    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('LEVEL COMPLETED!'), findsNothing);

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('LEVEL COMPLETED!'), findsOneWidget);
    expect(find.text('+120 Coins  •  +10 Diamonds'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(state.coins, 120);
    expect(state.gems, 10);

    await tester.tap(find.text('NEXT LEVEL  ▶'));
    await tester.pumpAndSettle();
    expect(find.text('EARTH • LEVEL 2: Rabbit'), findsOneWidget);
  });

  testWidgets('Earth reset restores puzzle hints and clears hint usage',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'hints': 3,
      'coins': 0,
      'gems': 0,
    });
    await GameState.instance.init();
    FeedbackService.soundEnabled = false;
    FeedbackService.vibrationEnabled = false;
    addTearDown(() {
      FeedbackService.soundEnabled = true;
      FeedbackService.vibrationEnabled = true;
    });

    await tester.pumpWidget(
      MaterialApp(
        home: GameplayScreen(planet: kPlanets.first, stage: 1),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Hint'));
    await tester.pumpAndSettle();
    expect(find.text('Hint (2)'), findsOneWidget);

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Hint (3)'), findsOneWidget);
    expect(find.text('0/4'), findsOneWidget);
  });
}
