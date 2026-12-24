import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../core/storage/save_store.dart';
import '../data/bikes.dart';
import '../data/cities.dart';
import '../data/delivery_result.dart';
import '../data/goals.dart';
import '../data/wardrobe.dart';
import '../game/control_layout.dart';
import '../game/controls.dart';

/// What changed after a ride, so the result screen can celebrate it.
class RideOutcome {
  RideOutcome({
    required this.result,
    required this.isNewBest,
    required this.farmanCompleted,
    required this.farmanReward,
    required this.unlockedCity,
    required this.readyAchievements,
    this.tutorialReward = 0,
  });

  final DeliveryResult result;
  final bool isNewBest;
  final bool farmanCompleted;
  final int farmanReward;
  final City? unlockedCity;
  final List<Achievement> readyAchievements;
  final int tutorialReward;
}

class Profile extends ChangeNotifier {
  Profile(this._store);

  final SaveStore _store;

  String playerName = 'Rider';
  int coins = 0;
  String bikeId = Bikes.sawari.id;
  int trayLevel = 0;
  bool haptics = true;
  bool sound = true;
  bool tips = true;
  ControlScheme controls = ControlScheme.buttons;
  double tiltSensitivity = 1;
  bool invertTilt = false;
  bool tutorialDone = false;
  ControlLayout layout = ControlLayout.standard;
  RiderLook look = const RiderLook();
  final Map<String, int> _paints = {};
  final Set<String> _wardrobe = {};
  final Set<String> _hintsSeen = {};
  String? _lastDaily;
  int dailyStreak = 0;
  String? goalBikeId;

  final Set<String> _ownedBikes = {Bikes.sawari.id};
  final Map<String, int> _stars = {};
  final Map<String, int> _bestScore = {};
  final Map<String, int> _bestChai = {};
  final Map<Stat, int> _stats = {};
  final Set<String> _claimed = {};
  final Set<String> _farmansDone = {};
  final Set<String> _seenCups = {};

  // ---------------------------------------------------------------- loading

  Future<void> load() async {
    final data = _store.read();
    if (data == null) return;

    playerName = data['name'] as String? ?? playerName;
    coins = data['coins'] as int? ?? 0;
    bikeId = data['bike'] as String? ?? bikeId;
    trayLevel = data['tray'] as int? ?? 0;
    haptics = data['haptics'] as bool? ?? true;
    sound = data['sound'] as bool? ?? true;
    tips = data['tips'] as bool? ?? true;
    controls = ControlScheme.byName(data['controls'] as String?);
    tiltSensitivity = (data['tiltSensitivity'] as num?)?.toDouble() ?? 1;
    invertTilt = data['invertTilt'] as bool? ?? false;
    tutorialDone = data['tutorialDone'] as bool? ?? false;
    layout = ControlLayout.fromJson(data['layout']);
    look = RiderLook.fromJson(data['look']);
    _paints.addAll(_ints(data['paints']));
    _wardrobe.addAll(_strings(data['wardrobe']));
    _hintsSeen.addAll(_strings(data['hints']));
    _lastDaily = data['lastDaily'] as String?;
    dailyStreak = data['dailyStreak'] as int? ?? 0;
    goalBikeId = data['goal'] as String?;

    _ownedBikes.addAll(_strings(data['bikes']));
    _claimed.addAll(_strings(data['claimed']));
    _farmansDone.addAll(_strings(data['farmans']));
    _seenCups.addAll(_strings(data['cups']));
    _stars.addAll(_ints(data['stars']));
    _bestScore.addAll(_ints(data['scores']));
    _bestChai.addAll(_ints(data['chai']));

    final stats = _ints(data['stats']);
    for (final stat in Stat.values) {
      _stats[stat] = stats[stat.name] ?? 0;
    }
    notifyListeners();
  }

  Future<void> _save() => _store.write({
        'name': playerName,
        'coins': coins,
        'bike': bikeId,
        'tray': trayLevel,
        'haptics': haptics,
        'sound': sound,
        'tips': tips,
        'controls': controls.name,
        'tiltSensitivity': tiltSensitivity,
        'invertTilt': invertTilt,
        'tutorialDone': tutorialDone,
        'layout': layout.toJson(),
        'look': look.toJson(),
        'paints': _paints,
        'wardrobe': _wardrobe.toList(),
        'hints': _hintsSeen.toList(),
        'lastDaily': _lastDaily,
        'dailyStreak': dailyStreak,
        'goal': goalBikeId,
        'bikes': _ownedBikes.toList(),
        'claimed': _claimed.toList(),
        'farmans': _farmansDone.toList(),
        'cups': _seenCups.toList(),
        'stars': _stars,
        'scores': _bestScore,
        'chai': _bestChai,
        'stats': {for (final e in _stats.entries) e.key.name: e.value},
      });

  static Iterable<String> _strings(Object? raw) => (raw as List?)?.cast<String>() ?? const [];

  static Map<String, int> _ints(Object? raw) =>
      (raw as Map?)?.map((k, v) => MapEntry(k as String, (v as num).toInt())) ?? {};

  // ---------------------------------------------------------------- reading

  Bike get bike => Bikes.byId(bikeId);
  bool ownsBike(Bike b) => _ownedBikes.contains(b.id);

  int starsFor(Level l) => _stars[l.id] ?? 0;
  int bestChaiFor(Level l) => _bestChai[l.id] ?? 0;
  int bestScoreFor(Level l) => _bestScore[l.id] ?? 0;
  int stat(Stat s) => _stats[s] ?? 0;

  int get totalStars => _stars.values.fold(0, (a, b) => a + b);
  int get totalScore => _bestScore.values.fold(0, (a, b) => a + b);

  /// Rank title shown on the Darbar.
  int get rank => 1 + totalStars ~/ 4;

  bool isCityUnlocked(City c) => totalStars >= c.starsToUnlock;

  bool isLevelUnlocked(Level l) {
    if (l.endless) {
      if (l.global <= 85) {
        return starsFor(Cities.allLevels.last) > 0;
      }
      return starsFor(Cities.levelForGlobal(l.global - 1)) > 0;
    }
    final city = Cities.byId(l.cityId);
    if (!isCityUnlocked(city)) return false;
    if (l.number == 1) return true;
    return starsFor(city.levels[l.number - 2]) > 0;
  }

  /// Highest endless level global number unlocked (`>= 85`, or `0` if locked).
  int get highestUnlockedEndless {
    if (starsFor(Cities.allLevels.last) == 0) return 0;
    var g = 85;
    while (starsFor(Cities.levelForGlobal(g)) > 0 && g < 10000) {
      g++;
    }
    return g;
  }

  bool hasSeenCup(String cupId) => _seenCups.contains(cupId);

  /// The first level the player hasn't passed yet, advancing infinitely into
  /// endless progressive stages once all 84 campaign levels are beaten.
  Level get nextLevel {
    for (final level in Cities.allLevels) {
      if (isLevelUnlocked(level) && starsFor(level) == 0) return level;
    }
    final endlessNext = highestUnlockedEndless;
    if (endlessNext >= 85) {
      return Cities.levelForGlobal(endlessNext);
    }
    return Cities.allLevels.lastWhere(isLevelUnlocked);
  }

  List<Level> get unlockedLevels {
    final base = Cities.allLevels.where(isLevelUnlocked).toList();
    final endlessMax = highestUnlockedEndless;
    if (endlessMax >= 85) {
      for (var g = 85; g <= endlessMax; g++) {
        base.add(Cities.levelForGlobal(g));
      }
    }
    return base;
  }

  DailyFarman get todaysFarman => DailyFarman.forDate(DateTime.now(), unlockedLevels);

  bool isFarmanDone(DailyFarman f) => _farmansDone.contains(f.dateKey);

  bool isClaimed(Achievement a) => _claimed.contains(a.id);
  bool isReady(Achievement a) => !isClaimed(a) && stat(a.stat) >= a.target;
  int get readyCount => Achievements.all.where(isReady).length;

  // ---------------------------------------------------------------- actions

  Future<void> markCupSeen(String cupId) async {
    if (_seenCups.add(cupId)) await _save();
  }

  Future<RideOutcome> recordRide(DeliveryResult r) async {
    final level = r.level;
    if (level.tutorial) return _recordTutorial(r);

    final readyBefore = Achievements.all.where(isReady).map((a) => a.id).toSet();
    final citiesBefore = Cities.all.where(isCityUnlocked).toSet();

    _bump(Stat.distance, r.distance.round());
    _bump(Stat.nearMisses, r.nearMisses);

    var isNewBest = false;
    var farmanCompleted = false;
    var farmanReward = 0;

    if (r.passed) {
      _bump(Stat.deliveries);
      if (r.grade == Grade.perfect) _bump(Stat.perfects);
      if (r.challans == 0) _bump(Stat.cleanRuns);
      if (level.weather == Weather.rainy) _bump(Stat.rainDeliveries);
      if (level.royal && starsFor(level) == 0) _bump(Stat.royalDeliveries);
      if (r.bestCombo > stat(Stat.bestCombo)) _stats[Stat.bestCombo] = r.bestCombo;

      if (r.stars > starsFor(level)) _stars[level.id] = r.stars;
      if (r.chaiPercent > bestChaiFor(level)) _bestChai[level.id] = r.chaiPercent;
      if (r.score > (_bestScore[level.id] ?? 0)) {
        _bestScore[level.id] = r.score;
        isNewBest = true;
      }

      final farman = todaysFarman;
      if (!isFarmanDone(farman) && farman.level.id == level.id && _meetsRule(farman.rule, r)) {
        _farmansDone.add(farman.dateKey);
        farmanCompleted = true;
        farmanReward = farman.reward;
      }
    }

    final earned = r.total + farmanReward;
    coins += earned;
    _bump(Stat.lifetimeCoins, earned);

    final newCity = Cities.all.where(isCityUnlocked).where((c) => !citiesBefore.contains(c)).firstOrNull;

    final ready = Achievements.all.where((a) => isReady(a) && !readyBefore.contains(a.id)).toList();

    await _save();
    notifyListeners();

    return RideOutcome(
      result: r,
      isNewBest: isNewBest,
      farmanCompleted: farmanCompleted,
      farmanReward: farmanReward,
      unlockedCity: newCity,
      readyAchievements: ready,
    );
  }

  Future<RideOutcome> _recordTutorial(DeliveryResult r) async {
    final firstTime = !tutorialDone && r.reason == EndReason.delivered;
    if (firstTime) {
      tutorialDone = true;
      coins += r.level.reward;
    }
    await _save();
    notifyListeners();
    return RideOutcome(
      result: r,
      isNewBest: false,
      farmanCompleted: false,
      farmanReward: 0,
      unlockedCity: null,
      readyAchievements: const [],
      tutorialReward: firstTime ? r.level.reward : 0,
    );
  }

  bool _meetsRule(FarmanRule rule, DeliveryResult r) => switch (rule) {
        FarmanRule.chai90 => r.chai >= 0.90,
        FarmanRule.noChallan => r.challans == 0,
        FarmanRule.perfect => r.grade == Grade.perfect,
      };

  void _bump(Stat s, [int by = 1]) => _stats[s] = stat(s) + by;

  Future<bool> buyBike(Bike b) async {
    if (ownsBike(b) || coins < b.price || !canBuy(b)) return false;
    coins -= b.price;
    _ownedBikes.add(b.id);
    bikeId = b.id;
    if (goalBikeId == b.id) goalBikeId = null;
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> selectBike(Bike b) async {
    if (!ownsBike(b)) return;
    bikeId = b.id;
    await _save();
    notifyListeners();
  }

  Future<bool> upgradeTray() async {
    if (trayLevel >= TrayUpgrades.maxLevel) return false;
    final price = TrayUpgrades.prices[trayLevel + 1];
    if (coins < price) return false;
    coins -= price;
    trayLevel++;
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> claim(Achievement a) async {
    if (!isReady(a)) return;
    _claimed.add(a.id);
    coins += a.reward;
    await _save();
    notifyListeners();
  }

  Future<void> rename(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    playerName = clean.length > 16 ? clean.substring(0, 16) : clean;
    await _save();
    notifyListeners();
  }

  Future<void> updateSettings({
    bool? haptics,
    bool? sound,
    bool? tips,
    ControlScheme? controls,
    double? tiltSensitivity,
    bool? invertTilt,
  }) async {
    this.haptics = haptics ?? this.haptics;
    this.sound = sound ?? this.sound;
    this.tips = tips ?? this.tips;
    this.controls = controls ?? this.controls;
    this.tiltSensitivity = tiltSensitivity ?? this.tiltSensitivity;
    this.invertTilt = invertTilt ?? this.invertTilt;
    await _save();
    notifyListeners();
  }

  // ------------------------------------------------------------ cosmetics

  int paintFor(Bike b) => _paints[b.id] ?? 0;

  /// The colour the equipped bike is painted, or its factory colour.
  Color get bikeColour => BikePaints.colours[paintFor(bike).clamp(0, BikePaints.colours.length - 1)] ?? bike.body;

  Future<void> paintBike(Bike b, int paint) async {
    if (!ownsBike(b)) return;
    _paints[b.id] = paint;
    await _save();
    notifyListeners();
  }

  bool ownsLook(String key, int price) => price == 0 || _wardrobe.contains(key);

  /// Buys the item if needed, then wears it. Returns false if too poor.
  Future<bool> wear(String key, int price, RiderLook next) async {
    if (!ownsLook(key, price)) {
      if (coins < price) return false;
      coins -= price;
      _wardrobe.add(key);
    }
    look = next;
    await _save();
    notifyListeners();
    return true;
  }

  // ------------------------------------------------------------ coaching

  Set<String> get hintsSeen => Set.unmodifiable(_hintsSeen);

  Future<void> markHintsSeen(Iterable<String> ids) async {
    final before = _hintsSeen.length;
    _hintsSeen.addAll(ids);
    if (_hintsSeen.length != before) await _save();
  }

  Future<void> resetHints() async {
    _hintsSeen.clear();
    await _save();
    notifyListeners();
  }

  bool canBuy(Bike b) => rank >= b.rank;

  /// The bike the player is saving up for, if any and not yet owned.
  Bike? get goal {
    final id = goalBikeId;
    if (id == null) return null;
    final b = Bikes.byId(id);
    return ownsBike(b) || b.id != id ? null : b;
  }

  /// Suggests the next bike up the ladder when no goal is set.
  Bike? get nextBike => Bikes.all.where((b) => !ownsBike(b)).firstOrNull;

  Future<void> setGoal(Bike? b) async {
    goalBikeId = b?.id;
    await _save();
    notifyListeners();
  }

  // --------------------------------------------------------- daily reward

  static const dailyRewards = [100, 150, 200, 250, 300, 400, 750];

  bool get dailyReady => _lastDaily != DailyFarman.keyFor(DateTime.now());

  /// Which day of the 7-day cycle the next claim is (0-based).
  int get dailyDay {
    final yesterday = DailyFarman.keyFor(DateTime.now().subtract(const Duration(days: 1)));
    final continues = _lastDaily == yesterday || !dailyReady;
    final streak = continues ? dailyStreak : 0;
    return dailyReady ? streak % 7 : (streak - 1) % 7;
  }

  Future<int> claimDaily() async {
    if (!dailyReady) return 0;
    final yesterday = DailyFarman.keyFor(DateTime.now().subtract(const Duration(days: 1)));
    dailyStreak = _lastDaily == yesterday ? dailyStreak + 1 : 1;
    _lastDaily = DailyFarman.keyFor(DateTime.now());
    final reward = dailyRewards[(dailyStreak - 1) % 7];
    coins += reward;
    await _save();
    notifyListeners();
    return reward;
  }

  Future<void> saveLayout(ControlLayout value) async {
    layout = value;
    await _save();
    notifyListeners();
  }

  Future<void> resetProgress() async {
    await _store.clear();
    playerName = 'Rider';
    coins = 0;
    bikeId = Bikes.sawari.id;
    trayLevel = 0;
    tutorialDone = false;
    _ownedBikes
      ..clear()
      ..add(Bikes.sawari.id);
    for (final m in [_stars, _bestScore, _bestChai]) {
      m.clear();
    }
    _stats.clear();
    _claimed.clear();
    _farmansDone.clear();
    _seenCups.clear();
    _paints.clear();
    _wardrobe.clear();
    _hintsSeen.clear();
    _lastDaily = null;
    dailyStreak = 0;
    goalBikeId = null;
    look = const RiderLook();
    notifyListeners();
  }
}
