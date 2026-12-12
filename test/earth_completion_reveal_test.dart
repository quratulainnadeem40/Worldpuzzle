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

    await tester.pumpWidget(
      MaterialApp(
        home: GameplayScreen(planet: kPlanets.first, stage: 1),
      ),
    );
    await tester.pumpAndSettle();

    const pieceOrder = [3, 0, 1, 2];
    for (var index = 0; index < pieceOrder.length; index++) {
      final piece = pieceOrder[index];
      final pieceFinder = find.byKey(ValueKey('earth-piece-$piece'));
      for (var attempt = 0;
          attempt < 5 && pieceFinder.evaluate().isEmpty;
          attempt++) {
        await tester.drag(
          find.byKey(const ValueKey('earth-picture-piece-tray')),
          const Offset(0, -100),
        );
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(pieceFinder);
      await tester.pumpAndSettle();
      final source = tester.getCenter(pieceFinder);
      final target = tester.getCenter(
        find.byKey(ValueKey('earth-slot-$piece')),
      );
      await _longPressDragFrom(tester, source, target);
      if (index == pieceOrder.length - 1) {
        await tester.pump();
        await tester.idle();
      } else {
        await tester.pumpAndSettle();
      }
    }

    final state = GameState.instance;
    expect(state.stageStars['1_1'], 3);
    expect(state.coins, 1370);
    expect(state.gems, 160);
    expect(find.text('4/4'), findsOneWidget);
    expect(find.text('PUZZLE COMPLETE!'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('PUZZLE COMPLETE!'), findsNothing);

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('PUZZLE COMPLETE!'), findsOneWidget);
    expect(find.text('+120 Coins  •  +10 Gems'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(state.coins, 1370);
    expect(state.gems, 160);

    await tester.tap(find.text('NEXT LEVEL  ▶'));
    await tester.pumpAndSettle();
    expect(find.text('EARTH • LEVEL 2: Rabbit'), findsOneWidget);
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
