import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/hub_modal.dart' as hub;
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
      expect(find.text('1'), findsNWidgets(4));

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
      expect(find.text('Day 1'), findsOneWidget);
      expect(find.text('200'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(-1000, 0));
      await tester.pumpAndSettle();
      expect(find.text('Day 7 ★'), findsOneWidget);
      expect(find.text('1400'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(1000, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Claim Day'));
      await tester.pumpAndSettle();
      expect(find.text('Come Back Tomorrow ✓'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();

      await state.recordStageWin(1, 2, 3);
      await state.recordStageWin(1, 3, 3);
      await tester.ensureVisible(find.text('Explorer Suits').first);
      await tester.tap(find.text('Explorer Suits').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Nebula Pulse Suit'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Nebula Pulse Suit'), findsOneWidget);
      expect(find.text('Deep cyan & violet zero-G gear'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final coinsBeforeSuitPurchase = state.coins;
      await tester.ensureVisible(find.text('500 🪙'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('500 🪙'));
      await tester.pumpAndSettle();
      expect(state.coins, coinsBeforeSuitPurchase - 500);
      expect(state.ownedSuits, contains(1));
      expect(find.text('Equipped ✓'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Shop').first);
      await tester.pumpAndSettle();
      expect(find.text('Equip'), findsOneWidget);
      await tester.ensureVisible(find.text('Equip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Equip'));
      await tester.pumpAndSettle();
      expect(state.equippedSuitIndex, 0);
      expect(find.text('Equipped ✓'), findsOneWidget);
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

  testWidgets('pending daily and rating notifications show on their cards',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();

    await tester.pumpWidget(
      const MaterialApp(home: RewardsAndMoreScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('1'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  test('category badges count only eligible, unclaimed items and persist',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();

    expect(state.achievementsNotificationCount, 0);
    expect(state.rewardsNotificationCount, 0);
    expect(state.dailyBonusNotificationCount, 1);
    expect(state.rateUsNotificationCount, 1);

    await state.recordStageWin(1, 1, 1);
    expect(state.achievementsNotificationCount, 1);
    expect(state.rewardsNotificationCount, 1);
    expect(state.dailyBonusNotificationCount, 1);

    expect(await state.claimAchievement('first_star'), isTrue);
    expect(state.achievementsNotificationCount, 0);
    expect(await state.claimAchievement('first_star'), isFalse);

    expect(await state.claimReward('star_gift_1'), isTrue);
    expect(state.rewardsNotificationCount, 0);
    expect(await state.claimReward('star_gift_1'), isFalse);
    expect(state.dailyBonusNotificationCount, 1);
    expect(state.rateUsNotificationCount, 1);

    state.coins = 1500;
    expect(await state.claimAchievement('rich_astronaut'), isTrue);
    expect(state.achievementsNotificationCount, 0);
    final coinsAfterClaims = state.coins;
    await state.init();
    expect(state.coins, coinsAfterClaims);
    expect(state.achievementsNotificationCount, 0);
    expect(state.rewardsNotificationCount, 0);
    expect(state.dailyBonusNotificationCount, 1);
    expect(state.rateUsNotificationCount, 1);
  });

  test('daily bonus advances one claim and prevents a duplicate for the day',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();

    final startingCoins = state.coins;
    final startingGems = state.gems;
    expect(state.dailyStreakDay, 1);
    expect(state.dailyBonusNotificationCount, 1);

    expect(await state.claimDailyBonus(), isTrue);
    expect(state.coins, startingCoins + 200);
    expect(state.gems, startingGems + 15);
    expect(state.dailyStreakDay, 2);
    expect(state.dailyClaimedToday, isTrue);
    expect(state.dailyBonusNotificationCount, 0);

    expect(await state.claimDailyBonus(), isFalse);
    expect(state.coins, startingCoins + 200);
    expect(state.gems, startingGems + 15);
    expect(state.dailyStreakDay, 2);

    await state.init();
    expect(state.coins, startingCoins + 200);
    expect(state.gems, startingGems + 15);
    expect(state.dailyStreakDay, 2);
    expect(state.dailyBonusNotificationCount, 0);
  });

  testWidgets('hub daily bonus cards scroll and show the claimed day',
      (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    hub.showHubModal(context, const hub.DailyBonusModal()),
                child: const Text('Open daily bonus'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open daily bonus'));
    await tester.pumpAndSettle();
    expect(find.text('Day 1'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(-1000, 0));
    await tester.pumpAndSettle();
    expect(find.text('Day 7 ★'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Claim Day 1 Bonus!'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claim Day 1 Bonus!'));
    await tester.pumpAndSettle();
    expect(state.dailyStreakDay, 2);
    expect(state.dailyBonusNotificationCount, 0);
    expect(find.text('Come Back Tomorrow ✓'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(1000, 0));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
