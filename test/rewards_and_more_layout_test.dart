import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/screens/rewards_and_more_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  testWidgets('all card dialogs fit standard and large mobile viewports',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();

    const sizes = [Size(360, 640), Size(430, 932)];
    const cardTitles = [
      'Achievements',
      'Rewards',
      'Shop',
      'Daily Bonus',
      'Explorer Suits',
      'Rate Us',
    ];

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        const MaterialApp(home: RewardsAndMoreScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (final title in cardTitles) {
        await tester.ensureVisible(find.text(title).first);
        await tester.tap(find.text(title).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$title at $size');
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull,
            reason: 'closing $title at $size');
      }
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets(
    'Rewards & More cards stay readable and claims update their popup state',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final state = GameState.instance;
      await state.init();
      await state.resetAllProgress();
      await state.recordStageWin(1, 1, 1);

      await tester.pumpWidget(
        const MaterialApp(home: RewardsAndMoreScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Achievements').first);
      await tester.pumpAndSettle();
      expect(find.text('Cosmic Explorer'), findsOneWidget);
      expect(find.text('Complete your first puzzle stage'), findsOneWidget);
      await tester.tap(find.text('Claim').first);
      await tester.pumpAndSettle();
      expect(find.text('Claimed ✓'), findsOneWidget);
      expect(find.text('Claim'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rewards').first);
      await tester.pumpAndSettle();
      expect(find.text('First Star Gift'), findsOneWidget);
      expect(find.text('Collect 1 star from any puzzle'), findsOneWidget);
      await tester.tap(find.text('Claim').first);
      await tester.pumpAndSettle();
      expect(find.text('Claimed ✓'), findsOneWidget);
      expect(find.text('Claim'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Shop').first);
      await tester.pumpAndSettle();
      expect(find.text('3x Puzzle Hints Pack'), findsOneWidget);
      expect(find.text('Currently owned: 3 Hints'), findsOneWidget);
      final coinsBeforePurchase = state.coins;
      final hintsBeforePurchase = state.hints;
      await tester.tap(find.text('250'));
      await tester.pumpAndSettle();
      expect(state.coins, coinsBeforePurchase - 250);
      expect(state.hints, hintsBeforePurchase + 3);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Daily Bonus').first);
      await tester.pumpAndSettle();
      expect(find.text('7-Day Daily Bonus'), findsOneWidget);
      await tester.tap(find.textContaining('Claim Day'));
      await tester.pumpAndSettle();
      expect(find.text('Come Back Tomorrow ✓'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Explorer Suits').first);
      await tester.tap(find.text('Explorer Suits').first);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -240));
      await tester.pumpAndSettle();
      expect(find.text('Nebula Pulse Suit'), findsOneWidget);
      expect(find.text('Deep cyan & violet zero-G gear'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Rate Us').first);
      await tester.tap(find.text('Rate Us').first);
      await tester.pumpAndSettle();
      expect(find.text('Enjoying the 8 Planets Adventure?'), findsOneWidget);
      expect(find.text('Submit Rating (+100 Coins)'), findsOneWidget);
      await tester.tap(find.text('Submit Rating (+100 Coins)'));
      await tester.pumpAndSettle();
      expect(state.ratedApp, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
