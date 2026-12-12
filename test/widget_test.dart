import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/screens/home_screen.dart';
import 'package:world_puzzle/screens/rewards_and_more_screen.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  testWidgets('shows badges for available reward cards and updates claims',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final state = GameState.instance;
    await state.init();
    await state.resetAllProgress();
    state.coins = 0;
    await state.recordStageWin(1, 1, 1);

    expect(state.unclaimedAchievementsCount, 1);
    expect(state.unclaimedRewardsCount, 1);
    expect(state.dailyBonusNotificationCount, 1);
    expect(state.totalNotificationCount, 4);

    await tester.pumpWidget(
      const MaterialApp(home: RewardsAndMoreScreen()),
    );

    expect(find.text('1'), findsWidgets);

    await tester.pumpWidget(const MaterialApp(home: MainHubScreen()));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('home-rewards-notification-badge')),
        matching: find.text('4'),
      ),
      findsOneWidget,
    );

    expect(await state.claimAchievement('first_star'), isTrue);
    expect(state.unclaimedAchievementCount, 0);
    expect(state.unclaimedRewardsCount, 1);
    expect(state.totalNotificationCount, 3);

    expect(await state.claimReward('star_gift_1'), isTrue);
    expect(state.unclaimedRewardsCount, 0);
    expect(state.totalNotificationCount, 2);

    await state.claimDailyBonus();
    expect(state.dailyBonusNotificationCount, 0);
    expect(state.totalNotificationCount, 1);

    await state.submitRating();
    expect(state.rateUsNotificationCount, 0);
    expect(state.totalNotificationCount, 0);
  });
}
