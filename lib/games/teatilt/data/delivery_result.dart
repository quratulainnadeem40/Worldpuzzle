import 'dart:math';

import 'cities.dart';

/// What the customer hands over at the door. Rolled fresh on every
/// delivery, so no two runs pay exactly the same.
class Gift {
  const Gift(this.name, this.amount, this.rare);
  final String name;
  final int amount;
  final bool rare;

  static const none = Gift('', 0, false);

  /// Better deliveries tilt the odds towards the bigger gifts.
  static Gift roll(Grade grade, int base, Random rng) {
    if (grade == Grade.failed) return none;
    final luck = switch (grade) {
      Grade.perfect => 0.25,
      Grade.excellent => 0.12,
      _ => 0.0,
    };
    final r = (rng.nextDouble() + luck).clamp(0.0, 1.0);
    if (r > 0.985) return const Gift('Jackpot!', 500, true);
    if (r > 0.9) return Gift('Golden kettle', base * 2 + 100, true);
    if (r > 0.72) return Gift('Big tip', base, false);
    if (r > 0.4) return Gift('Coin pouch', 40 + rng.nextInt(9) * 10, false);
    return Gift('Small tip', max(10, (base * (0.2 + rng.nextDouble() * 0.2)).round()), false);
  }
}

enum Grade {
  perfect('Perfect Delivery', 3),
  excellent('Excellent Delivery', 2),
  successful('Successful Delivery', 1),
  failed('Delivery Failed', 0);

  const Grade(this.label, this.stars);
  final String label;
  final int stars;

  /// Stars follow how much chai reached the customer.
  static Grade from(double chai, Level level) {
    if (chai < level.passMark) return Grade.failed;
    if (chai >= level.threeStarMark) return Grade.perfect;
    if (chai >= level.twoStarMark) return Grade.excellent;
    return Grade.successful;
  }
}

enum EndReason { delivered, spilled, quit }

/// Everything that happened on one ride, plus the payout worked out from it.
class DeliveryResult {
  DeliveryResult({
    required this.level,
    required this.chai,
    required this.seconds,
    required this.distance,
    required this.challans,
    required this.crashes,
    required this.bestCombo,
    this.nearMisses = 0,
    this.coins = 0,
    required this.reason,
    Random? random,
  }) : grade = reason == EndReason.delivered ? Grade.from(chai, level) : Grade.failed {
    gift = Gift.roll(grade, basePay, random ?? Random());
  }

  static const challanFine = 30;
  static const nearMissBonus = 10;

  final Level level;

  /// 0..1 share of tea still in the cups.
  final double chai;
  final double seconds;
  final double distance;
  final int challans;
  final int crashes;
  final int bestCombo;
  final int nearMisses;

  /// Coins picked up on the road.
  final int coins;
  late final Gift gift;

  static const coinValue = 2;
  final EndReason reason;
  final Grade grade;

  bool get passed => grade != Grade.failed;
  int get stars => grade.stars;
  int get chaiPercent => (chai * 100).round();

  /// The fare: smaller than before and scaled by how much chai arrived,
  /// because the real money is now on the road and in the gift.
  int get basePay {
    if (!passed) return 0;
    return (level.reward * 0.6 * level.cup.payMultiplier * chai).round();
  }

  /// Coins count even on a failed run: you picked them up.
  int get coinPay => coins * coinValue;

  int get tip => switch (grade) {
        Grade.perfect => level.cupCount * 20,
        Grade.excellent => level.cupCount * 10,
        _ => 0,
      };

  int get streakBonus => passed ? bestCombo * 5 : 0;

  int get nearMissPay => passed ? nearMisses * nearMissBonus : 0;

  int get fines => challans * challanFine;

  int get total => (basePay + tip + streakBonus + nearMissPay + coinPay + gift.amount - fines).clamp(0, 1 << 30);

  /// Leaderboard score. Rewards clean, full and quick deliveries.
  int get score {
    if (!passed) return 0;
    final par = level.length / 14;
    final timeBonus = ((par - seconds) * 10).clamp(0, 600).round();
    return (chai * 1000).round() + timeBonus + bestCombo * 25 + nearMisses * 30 + coins * 5 - challans * 100;
  }

  String get customerLine => switch (grade) {
        Grade.perfect => 'Piping hot, and not a single drop spilled!',
        Grade.excellent => 'Excellent! I will order again tomorrow.',
        Grade.successful => 'A little short, but at least it is hot.',
        Grade.failed => reason == EndReason.spilled
            ? 'Is this chai or an empty cup? Take it back.'
            : 'You cancelled this delivery. The order is still open whenever you are ready.',
      };
}
