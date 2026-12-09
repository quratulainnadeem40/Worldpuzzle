import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart' show kAchievements;
import 'feedback_service.dart';

class GameState extends ChangeNotifier {
  static final GameState instance = GameState._internal();
  static const _dailyBonusClaimDateKey = 'dailyBonusClaimDate';

  GameState._internal();

  late SharedPreferences _prefs;

  String playerName = 'Player_Abdullah';
  int playerLevel = 5;
  double levelProgress = 0.68;
  int coins = 1250;
  int gems = 150;
  int hints = 3;
  int selectedPlanetId = 1;
  int equippedSuitIndex = 0;
  int dailyStreakDay = 1;
  bool dailyClaimedToday = false;
  bool ratedApp = false;
  String? _lastDailyBonusClaimDate;

  Map<String, int> stageStars = {};
  Set<String> claimedAchievements = {};
  Set<int> ownedSuits = {0};

  Future<void> init({DateTime? currentDate}) async {
    _prefs = await SharedPreferences.getInstance();
    final today = currentDate ?? DateTime.now();

    playerName = _prefs.getString('playerName') ?? 'Player_Abdullah';
    playerLevel = _prefs.getInt('playerLevel') ?? 5;
    levelProgress = _prefs.getDouble('levelProgress') ?? 0.68;
    coins = _prefs.getInt('coins') ?? 1250;
    gems = _prefs.getInt('gems') ?? 150;
    hints = _prefs.getInt('hints') ?? 3;
    selectedPlanetId = _prefs.getInt('selectedPlanetId') ?? 1;
    equippedSuitIndex = _prefs.getInt('equippedSuitIndex') ?? 0;
    dailyStreakDay = (_prefs.getInt('dailyStreakDay') ?? 1).clamp(1, 7).toInt();
    final legacyDailyClaimed = _prefs.getBool('dailyClaimedToday') ?? false;
    _lastDailyBonusClaimDate = _prefs.getString(_dailyBonusClaimDateKey);
    if (_lastDailyBonusClaimDate == null) {
      dailyClaimedToday = legacyDailyClaimed;
      if (legacyDailyClaimed) {
        _lastDailyBonusClaimDate = _dateKey(today);
        await _prefs.setString(
          _dailyBonusClaimDateKey,
          _lastDailyBonusClaimDate!,
        );
      }
    } else {
      final lastClaimDate = DateTime.tryParse(_lastDailyBonusClaimDate!);
      if (lastClaimDate == null) {
        dailyStreakDay = 1;
        dailyClaimedToday = legacyDailyClaimed;
        _lastDailyBonusClaimDate = legacyDailyClaimed ? _dateKey(today) : null;
        if (_lastDailyBonusClaimDate == null) {
          await _prefs.remove(_dailyBonusClaimDateKey);
        } else {
          await _prefs.setString(
            _dailyBonusClaimDateKey,
            _lastDailyBonusClaimDate!,
          );
        }
      } else {
        final daysSinceLastClaim = _daysBetween(lastClaimDate, today);
        dailyClaimedToday = daysSinceLastClaim == 0;
        if (daysSinceLastClaim < 0 || daysSinceLastClaim > 1) {
          dailyStreakDay = 1;
        }
      }
    }
    ratedApp = _prefs.getBool('ratedApp') ?? false;

    FeedbackService.soundEnabled = _prefs.getBool('soundEnabled') ?? true;
    FeedbackService.vibrationEnabled =
        _prefs.getBool('vibrationEnabled') ?? true;

    final rawStars = _prefs.getString('stageStars');
    if (rawStars != null) {
      final decoded = jsonDecode(rawStars) as Map<String, dynamic>;
      stageStars = decoded.map(
        (key, value) => MapEntry(key, value as int),
      );
    }

    claimedAchievements =
        (_prefs.getStringList('claimedAchievements') ?? []).toSet();

    ownedSuits =
        (_prefs.getStringList('ownedSuits') ?? ['0']).map(int.parse).toSet();

    notifyListeners();
  }

  Future<void> _save() async {
    await _prefs.setString('playerName', playerName);
    await _prefs.setInt('playerLevel', playerLevel);
    await _prefs.setDouble('levelProgress', levelProgress);
    await _prefs.setInt('coins', coins);
    await _prefs.setInt('gems', gems);
    await _prefs.setInt('hints', hints);
    await _prefs.setInt('selectedPlanetId', selectedPlanetId);
    await _prefs.setInt('equippedSuitIndex', equippedSuitIndex);
    await _prefs.setInt('dailyStreakDay', dailyStreakDay);
    await _prefs.setBool('dailyClaimedToday', dailyClaimedToday);
    if (_lastDailyBonusClaimDate == null) {
      await _prefs.remove(_dailyBonusClaimDateKey);
    } else {
      await _prefs.setString(
        _dailyBonusClaimDateKey,
        _lastDailyBonusClaimDate!,
      );
    }
    await _prefs.setBool('ratedApp', ratedApp);
    await _prefs.setBool('soundEnabled', FeedbackService.soundEnabled);
    await _prefs.setBool('vibrationEnabled', FeedbackService.vibrationEnabled);

    await _prefs.setString('stageStars', jsonEncode(stageStars));
    await _prefs.setStringList(
        'claimedAchievements', claimedAchievements.toList());
    await _prefs.setStringList(
        'ownedSuits', ownedSuits.map((e) => e.toString()).toList());

    notifyListeners();
  }

  void notifyStateChanged() => notifyListeners();

  int getPlanetCompletedStages(int planetId) {
    int count = 0;
    for (int s = 1; s <= 8; s++) {
      if ((stageStars['${planetId}_$s'] ?? 0) > 0) {
        count++;
      }
    }
    return count;
  }

  int get totalStars => stageStars.values.fold(0, (a, b) => a + b);

  int achievementProgress(String id) {
    switch (id) {
      case 'first_star':
      case 'five_stars':
        return totalStars;
      case 'earth_master':
        return getPlanetCompletedStages(1);
      case 'rich_astronaut':
        return coins;
      default:
        return 0;
    }
  }

  bool isAchievementUnlocked(String id) {
    final matches = kAchievements.where((item) => item.id == id);
    if (matches.isEmpty) return false;

    return achievementProgress(id) >= matches.first.target;
  }

  // ACHIEVEMENT NOTIFICATION
  int get unclaimedAchievementsCount {
    return kAchievements.where((item) {
      return isAchievementUnlocked(item.id) &&
          !claimedAchievements.contains(item.id);
    }).length;
  }

  int get unclaimedAchievementCount => unclaimedAchievementsCount;

  // DAILY BONUS NOTIFICATION
  int get dailyBonusNotificationCount {
    return dailyClaimedToday ? 0 : 1;
  }

  int get rateUsNotificationCount => ratedApp ? 0 : 1;

  // REWARDS NOTIFICATION
  // Daily bonus is counted separately and not duplicated here.
  int get unclaimedRewardsCount {
    return unclaimedAchievementsCount;
  }

  // HOME SCREEN INDICATOR
  int get totalNotificationCount {
    return unclaimedAchievementsCount +
        dailyBonusNotificationCount +
        rateUsNotificationCount;
  }

  bool get hasNotifications => totalNotificationCount > 0;

  void selectPlanet(int id) {
    selectedPlanetId = id;
    _save();
  }

  Future<void> recordStageWin(int planetId, int stage, int starsEarned) async {
    final key = '${planetId}_$stage';
    final previous = stageStars[key] ?? 0;
    final isFirstClear = previous == 0;

    if (starsEarned > previous) {
      stageStars[key] = starsEarned;
    }

    coins += isFirstClear ? 120 : 30;
    if (isFirstClear) gems += 10;

    levelProgress += isFirstClear ? 0.25 : 0.08;

    if (levelProgress >= 1.0) {
      playerLevel++;
      levelProgress -= 1.0;
    }

    await _save();
  }

  Future<bool> useHint() async {
    if (hints > 0) {
      hints--;
      await _save();
      return true;
    }

    if (coins >= 100) {
      coins -= 100;
      await _save();
      return true;
    }

    return false;
  }

  Future<bool> buyShopItem({
    required int coinCost,
    required int gemCost,
    int addCoins = 0,
    int addGems = 0,
    int addHints = 0,
    int? unlockSuit,
  }) async {
    if (coinCost < 0 ||
        gemCost < 0 ||
        addCoins < 0 ||
        addGems < 0 ||
        addHints < 0 ||
        (unlockSuit != null && unlockSuit < 0) ||
        coins < coinCost ||
        gems < gemCost ||
        (unlockSuit != null && ownedSuits.contains(unlockSuit))) {
      return false;
    }

    coins = coins - coinCost + addCoins;
    gems = gems - gemCost + addGems;
    hints += addHints;

    if (unlockSuit != null) {
      ownedSuits.add(unlockSuit);
      equippedSuitIndex = unlockSuit;
    }

    await _save();
    return true;
  }

  Future<void> equipSuit(int index) async {
    if (ownedSuits.contains(index)) {
      equippedSuitIndex = index;
      await _save();
    }
  }

  Future<bool> claimDailyBonus({DateTime? currentDate}) async {
    if (dailyClaimedToday) return false;

    dailyClaimedToday = true;
    _lastDailyBonusClaimDate = _dateKey(currentDate ?? DateTime.now());
    coins += 200 * dailyStreakDay;
    gems += 15;

    if (dailyStreakDay < 7) {
      dailyStreakDay++;
    }

    await _save();
    return true;
  }

  Future<bool> claimAchievement(String id) async {
    final matches = kAchievements.where((item) => item.id == id);

    if (matches.isEmpty || claimedAchievements.contains(id)) {
      return false;
    }

    final achievement = matches.first;

    if (achievementProgress(id) < achievement.target) {
      return false;
    }

    claimedAchievements.add(id);
    coins += achievement.rewardCoins;

    await _save();
    return true;
  }

  Future<void> submitRating() async {
    if (!ratedApp) {
      ratedApp = true;
      coins += 100;
      await _save();
    }
  }

  Future<void> updateProfileName(String name) async {
    if (name.trim().isNotEmpty) {
      playerName = name.trim();
      await _save();
    }
  }

  Future<void> toggleSound(bool val) async {
    FeedbackService.soundEnabled = val;
    await _save();
  }

  Future<void> toggleVibration(bool val) async {
    FeedbackService.vibrationEnabled = val;
    await _save();
  }

  Future<void> resetAllProgress() async {
    await _prefs.clear();

    stageStars.clear();
    claimedAchievements.clear();
    ownedSuits = {0};

    playerName = 'Player_Abdullah';
    playerLevel = 5;
    levelProgress = 0.68;
    coins = 1250;
    gems = 150;
    hints = 3;
    selectedPlanetId = 1;
    equippedSuitIndex = 0;
    dailyStreakDay = 1;
    dailyClaimedToday = false;
    ratedApp = false;
    _lastDailyBonusClaimDate = null;

    await _save();
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static int _daysBetween(DateTime from, DateTime to) {
    final fromDay = DateTime.utc(from.year, from.month, from.day);
    final toDay = DateTime.utc(to.year, to.month, to.day);
    return toDay.difference(fromDay).inDays;
  }
}
