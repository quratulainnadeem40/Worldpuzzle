import 'dart:math';

import 'cities.dart';

/// Lifetime counters that achievements read from.
enum Stat {
  deliveries,
  perfects,
  distance,
  cleanRuns,
  rainDeliveries,
  royalDeliveries,
  lifetimeCoins,
  bestCombo,
  nearMisses,
}

class Achievement {
  const Achievement(this.id, this.title, this.description, this.stat, this.target, this.reward);

  final String id;
  final String title;
  final String description;
  final Stat stat;
  final int target;
  final int reward;
}

abstract final class Achievements {
  static const all = [
    Achievement('first', 'First Chai', 'Complete your first delivery', Stat.deliveries, 1, 100),
    Achievement('regular', 'Regular Chaiwala', 'Complete 25 deliveries', Stat.deliveries, 25, 600),
    Achievement('veteran', 'Veteran', 'Complete 100 deliveries', Stat.deliveries, 100, 2500),
    Achievement('perfect5', 'Not a Drop', 'Make 5 perfect deliveries', Stat.perfects, 5, 500),
    Achievement('combo10', 'Butter Smooth', 'Reach a x10 smooth streak', Stat.bestCombo, 10, 400),
    Achievement('nearmiss', 'Close Call', 'Pull off 25 near misses', Stat.nearMisses, 25, 500),
    Achievement('distance', 'Long Haul', 'Ride 25 km in total', Stat.distance, 25000, 450),
    Achievement('lawful', 'Law Abiding', 'Finish 10 rides without a fine', Stat.cleanRuns, 10, 500),
    Achievement('rain', 'Rain Rider', 'Deliver 3 orders in the rain', Stat.rainDeliveries, 3, 350),
    Achievement('royal1', 'Royal Guest', 'Complete a Royal order', Stat.royalDeliveries, 1, 700),
    Achievement('royal4', 'Court Favourite', 'Complete four Royal orders', Stat.royalDeliveries, 4, 1500),
    Achievement('royal8', "The Emperor's Chaiwala", 'Complete eight Royal orders', Stat.royalDeliveries, 8, 4000),
    Achievement('seth', 'Big Boss', 'Earn ₨ 10,000 in total', Stat.lifetimeCoins, 10000, 1000),
  ];
}

enum FarmanRule {
  chai90('Deliver with 90% chai or more'),
  noChallan('Deliver without a single fine'),
  perfect('Make a perfect delivery');

  const FarmanRule(this.text);
  final String text;
}

/// One special order per day, the same for everyone on that date.
class DailyFarman {
  const DailyFarman({
    required this.dateKey,
    required this.level,
    required this.rule,
    required this.reward,
  });

  final String dateKey;
  final Level level;
  final FarmanRule rule;
  final int reward;

  static String keyFor(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// [unlocked] limits the pick to cities the player can actually ride in.
  factory DailyFarman.forDate(DateTime date, List<Level> unlocked) {
    final key = keyFor(date);
    final rng = Random(date.year * 1000 + date.month * 40 + date.day);
    final pool = unlocked.where((l) => !l.royal).toList();
    final level = pool[rng.nextInt(pool.length)];
    final rule = FarmanRule.values[rng.nextInt(FarmanRule.values.length)];
    final reward = 250 + rng.nextInt(6) * 30;
    return DailyFarman(dateKey: key, level: level, rule: rule, reward: reward);
  }
}
