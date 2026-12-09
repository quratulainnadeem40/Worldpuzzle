import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/service/storage_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('daily bonus persists the claim date and advances consecutive streaks',
      () async {
    final state = GameState.instance;
    final dayOne = DateTime(2026, 12, 9);
    await state.init(currentDate: dayOne);

    expect(await state.claimDailyBonus(currentDate: dayOne), isTrue);
    expect(await state.claimDailyBonus(currentDate: dayOne), isFalse);
    expect(state.coins, 1450);
    expect(state.gems, 165);
    expect(state.dailyStreakDay, 2);

    await state.init(currentDate: DateTime(2026, 12, 10));
    expect(state.dailyClaimedToday, isFalse);
    expect(state.dailyStreakDay, 2);
    expect(
      await state.claimDailyBonus(currentDate: DateTime(2026, 12, 10)),
      isTrue,
    );
    expect(state.coins, 1850);
    expect(state.dailyStreakDay, 3);

    await state.init(currentDate: DateTime(2026, 12, 12));
    expect(state.dailyClaimedToday, isFalse);
    expect(state.dailyStreakDay, 1);
    expect(
      await state.claimDailyBonus(currentDate: DateTime(2026, 12, 12)),
      isTrue,
    );
    expect(state.dailyStreakDay, 2);
  });

  test('legacy daily claim state migrates without granting a duplicate',
      () async {
    SharedPreferences.setMockInitialValues({
      'dailyClaimedToday': true,
      'dailyStreakDay': 4,
    });
    final state = GameState.instance;

    await state.init(currentDate: DateTime(2026, 12, 9));
    expect(state.dailyClaimedToday, isTrue);
    expect(
      await state.claimDailyBonus(currentDate: DateTime(2026, 12, 9)),
      isFalse,
    );

    await state.init(currentDate: DateTime(2026, 12, 10));
    expect(state.dailyClaimedToday, isFalse);
    expect(state.dailyStreakDay, 4);
  });

  test('shop purchases persist and prevent duplicate suit charges', () async {
    SharedPreferences.setMockInitialValues({
      'coins': 500,
      'gems': 100,
      'hints': 1,
    });
    final state = GameState.instance;
    await state.init(currentDate: DateTime(2026, 12, 9));

    expect(
      await state.buyShopItem(
        coinCost: 250,
        gemCost: 0,
        addHints: 3,
      ),
      isTrue,
    );
    expect(
      await state.buyShopItem(
        coinCost: 0,
        gemCost: 50,
        unlockSuit: 1,
      ),
      isTrue,
    );
    expect(state.coins, 250);
    expect(state.gems, 50);
    expect(state.hints, 4);
    expect(state.ownedSuits, contains(1));
    expect(state.equippedSuitIndex, 1);

    expect(
      await state.buyShopItem(
        coinCost: 0,
        gemCost: 50,
        unlockSuit: 1,
      ),
      isFalse,
    );
    expect(
      await state.buyShopItem(
        coinCost: 0,
        gemCost: 80,
        unlockSuit: 2,
      ),
      isFalse,
    );
    expect(state.gems, 50);

    await state.init(currentDate: DateTime(2026, 12, 9));
    expect(state.coins, 250);
    expect(state.gems, 50);
    expect(state.hints, 4);
    expect(state.ownedSuits, contains(1));
    expect(state.equippedSuitIndex, 1);
  });
}
