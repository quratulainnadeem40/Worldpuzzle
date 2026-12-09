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

    SharedPreferences.setMockInitialValues({'coins': 1000});
    final state = GameState.instance;
    await state.init();

    await state.recordStageWin(1, 1, 1);
    expect(state.unclaimedAchievementsCount, 1);
    expect(state.unclaimedRewardsCount, 1);
    expect(state.totalNotificationCount, 3);

    await tester.pumpWidget(
      const MaterialApp(home: RewardsAndMoreScreen()),
    );

    expect(find.text('1'), findsNWidgets(4));

    await tester.pumpWidget(const MaterialApp(home: MainHubScreen()));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('home-rewards-notification-badge')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );

    expect(await state.claimAchievement('first_star'), isTrue);
    expect(state.unclaimedAchievementCount, 0);
    expect(state.unclaimedRewardsCount, 0);
    expect(state.totalNotificationCount, 2);

    await state.claimDailyBonus();
    expect(state.dailyBonusNotificationCount, 0);
    expect(state.totalNotificationCount, 1);

    await state.submitRating();
    expect(state.rateUsNotificationCount, 0);
    expect(state.unclaimedAchievementCount, 1);
    expect(state.unclaimedRewardsCount, 1);
    expect(state.totalNotificationCount, 1);

    expect(await state.claimAchievement('rich_astronaut'), isTrue);
    expect(state.unclaimedRewardsCount, 0);
    expect(state.totalNotificationCount, 0);
  });
}
