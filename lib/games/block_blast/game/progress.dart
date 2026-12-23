import '../services/storage.dart';
import '../util.dart';
import 'seeded_random.dart';

/// What a reward gives.
class Reward {
  final int coins, undo, bomb, shuf, hint;
  const Reward({this.coins = 0, this.undo = 0, this.bomb = 0, this.shuf = 0, this.hint = 0});

  void give() {
    Store.coins = Store.coins + coins;
    if (undo > 0) Store.addInv('undo', undo);
    if (bomb > 0) Store.addInv('bomb', bomb);
    if (shuf > 0) Store.addInv('shuf', shuf);
    if (hint > 0) Store.addInv('hint', hint);
  }

  String get label {
    final parts = <String>[];
    if (coins > 0) parts.add('${fmt(coins)} coins');
    if (undo > 0) parts.add('$undo Undo');
    if (bomb > 0) parts.add('$bomb Bomb');
    if (shuf > 0) parts.add('$shuf Shuffle');
    if (hint > 0) parts.add('$hint Hint');
    return parts.join(' + ');
  }
}

// =====================================================================
// DAILY STREAK: clear 10 lines a day to keep it. 7-day reward calendar.
// =====================================================================

class Streak {
  static const int goal = 10;
  static const int saveCost = 50;

  static const List<Reward> calendar = [
    Reward(coins: 20),
    Reward(coins: 30),
    Reward(coins: 30, undo: 1),
    Reward(coins: 50),
    Reward(coins: 50, bomb: 1),
    Reward(coins: 70),
    Reward(coins: 150, undo: 1, bomb: 1, shuf: 1),
  ];

  static int get _count => Store.geti('sk_count');
  static int get _last => Store.p.getInt('sk_last') ?? -999;

  static bool get doneToday => _last == today;

  /// Current streak in days (0 if a day was missed).
  static int get count => (_last >= today - 1) ? _count : 0;

  static int get maxEver => Store.geti('sk_max');

  /// Lines cleared today towards the goal.
  static int get todayLines => Store.geti('sk_day') == today ? Store.geti('sk_lines') : 0;

  /// Missed exactly yesterday, so the streak can still be saved today.
  static bool get canSave => _count > 0 && _last == today - 2;

  /// Days ticked in the current 7-day cycle (0..7).
  static int get cycleDone {
    final c = count;
    if (c == 0) return 0;
    return doneToday ? ((c - 1) % 7) + 1 : c % 7;
  }

  /// Calendar day (1..7) whose reward is earned today.
  static int get rewardDay => doneToday ? ((_count - 1) % 7) + 1 : (count % 7) + 1;

  static bool get canClaim => doneToday && Store.geti('sk_claimed') != today;

  /// Adds cleared lines. Returns true the moment today's goal is reached.
  static bool addLines(int n) {
    if (Store.geti('sk_day') != today) {
      Store.seti('sk_day', today);
      Store.seti('sk_lines', 0);
    }
    Store.addi('sk_lines', n);
    if (doneToday || Store.geti('sk_lines') < goal) return false;
    final c = (_last == today - 1) ? _count + 1 : 1;
    Store.seti('sk_count', c);
    Store.seti('sk_last', today);
    if (c > maxEver) Store.seti('sk_max', c);
    return true;
  }

  /// Pays out today's calendar reward.
  static Reward claim() {
    final r = calendar[rewardDay - 1];
    if (!canClaim) return const Reward();
    r.give();
    Store.seti('sk_claimed', today);
    return r;
  }

  /// Keeps the streak alive after missing yesterday (pay with coins, or after a rewarded ad).
  static bool save({bool free = false}) {
    if (!canSave) return false;
    if (!free) {
      if (Store.coins < saveCost) return false;
      Store.coins = Store.coins - saveCost;
    }
    Store.seti('sk_last', today - 1);
    return true;
  }
}

// =====================================================================
// DAILY MISSIONS: three small tasks a day, picked from a pool.
// =====================================================================

class MissionDef {
  final String id, text, stat;
  final int target;
  const MissionDef(this.id, this.text, this.stat, this.target);
}

class MissionView {
  final MissionDef def;
  final int value;
  final bool claimed;
  const MissionView(this.def, this.value, this.claimed);
  bool get done => value >= def.target;
  double get progress => (value / def.target).clamp(0.0, 1.0);
}

class Missions {
  static const int reward = 25;
  static const int allBonus = 50;

  static const List<MissionDef> pool = [
    MissionDef('lines', 'Clear 20 lines', 'lines', 20),
    MissionDef('combo', 'Reach a x3 combo', 'combo', 3),
    MissionDef('multi', 'Clear 2+ lines at once, 3 times', 'multi', 3),
    MissionDef('score', 'Score 1,500 in one game', 'score', 1500),
    MissionDef('games', 'Play 3 games', 'games', 3),
    MissionDef('powers', 'Use 2 power-ups', 'powers', 2),
    MissionDef('pieces', 'Place 60 pieces', 'pieces', 60),
    MissionDef('events', 'Complete 2 surprise events', 'events', 2),
    MissionDef('zen', 'Play a Zen game', 'zen', 1),
    MissionDef('rush', 'Score 800 in Time Rush', 'rush', 800),
  ];

  /// Stats that keep the highest value instead of adding up.
  static const Set<String> _maxStats = {'combo', 'score', 'rush'};

  static void _rollover() {
    if (Store.geti('ms_day') == today) return;
    Store.seti('ms_day', today);
    for (final s in {for (final m in pool) m.stat}) {
      Store.seti('ms_s_$s', 0);
    }
    for (var i = 0; i < 3; i++) {
      Store.setb('ms_c_$i', false);
    }
    Store.setb('ms_bonus', false);
  }

  /// Today's three missions (the same for everyone on the same day).
  static List<MissionDef> get todays {
    final rng = SeededRandom(today * 2654435 + 97);
    final idx = List<int>.generate(pool.length, (i) => i)..shuffle(rng);
    return [for (final i in idx.take(3)) pool[i]];
  }

  static List<MissionView> get views {
    _rollover();
    final t = todays;
    return [for (var i = 0; i < 3; i++) MissionView(t[i], Store.geti('ms_s_${t[i].stat}'), Store.getb('ms_c_$i'))];
  }

  static int get claimable => views.where((v) => v.done && !v.claimed).length;

  /// Records progress. Returns the texts of missions that just got completed.
  static List<String> record(String stat, int amount) {
    _rollover();
    final before = views;
    final key = 'ms_s_$stat';
    if (_maxStats.contains(stat)) {
      if (amount > Store.geti(key)) Store.seti(key, amount);
    } else {
      Store.addi(key, amount);
    }
    final after = views;
    return [
      for (var i = 0; i < 3; i++)
        if (!before[i].done && after[i].done) after[i].def.text
    ];
  }

  /// Claims one mission. Returns the coins given (bonus included when all three are claimed).
  static int claim(int i) {
    final v = views;
    if (i < 0 || i >= v.length || !v[i].done || v[i].claimed) return 0;
    Store.setb('ms_c_$i', true);
    var coins = reward;
    if (!Store.getb('ms_bonus') && List.generate(3, (j) => Store.getb('ms_c_$j')).every((c) => c)) {
      Store.setb('ms_bonus', true);
      Store.setb('ach_allMissions', true);
      coins += allBonus;
    }
    Store.coins = Store.coins + coins;
    return coins;
  }
}

// =====================================================================
// ACHIEVEMENTS: lifetime goals, paid out automatically when unlocked.
// =====================================================================

class AchievementDef {
  final String id, title, desc, icon;
  final int coins;
  final bool Function() check;
  const AchievementDef(this.id, this.title, this.desc, this.icon, this.coins, this.check);
}

class Achievements {
  static int get _bestZen => Store.geti('best_zen');
  static int get _bestRush => Store.geti('best_rush');

  static final List<AchievementDef> all = [
    AchievementDef('first', 'First blast', 'Clear your first line', 'star', 20, () => Store.lines >= 1),
    AchievementDef('lines100', 'Line breaker', 'Clear 100 lines', 'star', 50, () => Store.lines >= 100),
    AchievementDef('lines1000', 'Line legend', 'Clear 1,000 lines', 'crown', 150, () => Store.lines >= 1000),
    AchievementDef('combo5', 'Combo starter', 'Reach a x5 combo', 'flame', 50, () => Store.bestCombo >= 5),
    AchievementDef('combo10', 'Block Blast', 'Reach a x10 combo', 'crown', 150, () => Store.bestCombo >= 10),
    AchievementDef('perfect', 'Spotless', 'Get a PERFECT clear', 'star', 75, () => Store.perfects >= 1),
    AchievementDef('score2k', 'Rising star', 'Score 2,000 in Classic', 'trophy', 40, () => Store.best >= 2000),
    AchievementDef('score5k', 'High roller', 'Score 5,000 in Classic', 'trophy', 80, () => Store.best >= 5000),
    AchievementDef('score10k', 'Royal record', 'Score 10,000 in Classic', 'crown', 200, () => Store.best >= 10000),
    AchievementDef('defuse', 'Bomb squad', 'Defuse a time bomb', 'bomb', 40, () => Store.geti('ach_defused') >= 1),
    AchievementDef('golden', 'Gold digger', 'Clear a golden line', 'coin', 40, () => Store.geti('ach_gold') >= 1),
    AchievementDef('games10', 'Regular', 'Play 10 games', 'gift', 50, () => Store.games >= 10),
    AchievementDef('games50', 'Devoted', 'Play 50 games', 'gift', 150, () => Store.games >= 50),
    AchievementDef('streak7', 'Week warrior', 'Keep a 7-day streak', 'flame', 150, () => Streak.maxEver >= 7),
    AchievementDef('theme', 'New look', 'Buy a theme in the shop', 'bag', 50, () => Store.ownedThemes.length > 1),
    AchievementDef('missions', 'Busy day', 'Finish all 3 daily missions', 'target', 60, () => Store.getb('ach_allMissions')),
    AchievementDef('zen', 'Inner peace', 'Score 3,000 in Zen', 'leaf', 80, () => _bestZen >= 3000),
    AchievementDef('rush', 'Speed demon', 'Score 2,000 in Time Rush', 'timer', 80, () => _bestRush >= 2000),
  ];

  static Set<String> get unlocked => Store.getl('ach_done').toSet();

  /// Unlocks anything newly earned, pays its coins and returns it.
  static List<AchievementDef> check() {
    final done = unlocked;
    final fresh = <AchievementDef>[];
    for (final a in all) {
      if (!done.contains(a.id) && a.check()) {
        done.add(a.id);
        fresh.add(a);
        Store.coins = Store.coins + a.coins;
      }
    }
    if (fresh.isNotEmpty) Store.setl('ach_done', done.toList());
    return fresh;
  }
}

// =====================================================================
// One entry point the game calls; returns messages to show as banners.
// =====================================================================

class Progress {
  static List<String> _wrap(List<String> missions, {bool goal = false}) {
    final out = <String>[];
    if (goal) out.add('Daily goal complete! Claim your streak reward');
    for (final m in missions) {
      out.add('Mission complete: $m');
    }
    for (final a in Achievements.check()) {
      out.add('Achievement: ${a.title} (+${a.coins} coins)');
    }
    return out;
  }

  static List<String> onLines(int lines, int combo) {
    final goal = Streak.addLines(lines);
    final m = <String>[
      ...Missions.record('lines', lines),
      ...Missions.record('combo', combo),
      if (lines >= 2) ...Missions.record('multi', 1),
    ];
    return _wrap(m, goal: goal);
  }

  static List<String> onPlace() => _wrap(Missions.record('pieces', 1));
  static List<String> onPower() => _wrap(Missions.record('powers', 1));

  static List<String> onEvent(String kind) {
    if (kind == 'defuse') Store.addi('ach_defused', 1);
    if (kind == 'gold') Store.addi('ach_gold', 1);
    return _wrap(Missions.record('events', 1));
  }

  static List<String> onScore(int score, String mode) {
    return _wrap([
      if (mode == 'classic' || mode == 'daily') ...Missions.record('score', score),
      if (mode == 'rush') ...Missions.record('rush', score),
    ]);
  }

  static List<String> onGameEnd(String mode) {
    return _wrap([
      ...Missions.record('games', 1),
      if (mode == 'zen') ...Missions.record('zen', 1),
    ]);
  }
}
