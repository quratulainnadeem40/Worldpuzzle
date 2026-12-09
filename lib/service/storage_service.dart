import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_puzzle/model/game_model.dart'
    show kAchievements, kPlanets, PlanetConfig;
import 'feedback_service.dart';

class GameState extends ChangeNotifier {
  static final GameState instance = GameState._internal();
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

  Map<String, int> stageStars = {};
  Set<String> claimedAchievements = {};
  Set<int> ownedSuits = {0};

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    playerName = _prefs.getString('playerName') ?? 'Player_Abdullah';
    playerLevel = _prefs.getInt('playerLevel') ?? 5;
    levelProgress = _prefs.getDouble('levelProgress') ?? 0.68;
    coins = _prefs.getInt('coins') ?? 1250;
    gems = _prefs.getInt('gems') ?? 150;
    hints = _prefs.getInt('hints') ?? 3;
    selectedPlanetId = _prefs.getInt('selectedPlanetId') ?? 1;
    equippedSuitIndex = _prefs.getInt('equippedSuitIndex') ?? 0;
    dailyStreakDay = _prefs.getInt('dailyStreakDay') ?? 1;
    dailyClaimedToday = _prefs.getBool('dailyClaimedToday') ?? false;
    ratedApp = _prefs.getBool('ratedApp') ?? false;

    FeedbackService.soundEnabled = _prefs.getBool('soundEnabled') ?? true;
    FeedbackService.vibrationEnabled =
        _prefs.getBool('vibrationEnabled') ?? true;

    final rawStars = _prefs.getString('stageStars');
    final decodedStars = rawStars == null
        ? <String, dynamic>{}
        : jsonDecode(rawStars) as Map<String, dynamic>;
    stageStars = decodedStars.map(
      (key, value) => MapEntry(key, value as int),
    );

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

  bool isPlanetUnlocked(int planetId) {
    final planetIndex = kPlanets.indexWhere((planet) => planet.id == planetId);
    if (planetIndex < 0) return false;
    if (planetIndex == 0) return true;

    return getPlanetCompletedStages(kPlanets[planetIndex - 1].id) == 8;
  }

  bool isStageUnlocked(int planetId, int stage) {
    if (stage < 1 || stage > 8 || !isPlanetUnlocked(planetId)) return false;
    if (stage == 1) return true;

    return (stageStars['${planetId}_${stage - 1}'] ?? 0) > 0;
  }

  PlanetConfig? nextPlanetAfter(int planetId) {
    final planetIndex = kPlanets.indexWhere((planet) => planet.id == planetId);
    if (planetIndex < 0 ||
        planetIndex == kPlanets.length - 1 ||
        !isPlanetUnlocked(planetId) ||
        getPlanetCompletedStages(planetId) != 8) {
      return null;
    }

    return kPlanets[planetIndex + 1];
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
    if (!isPlanetUnlocked(id)) return;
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

    if (isFirstClear) {
      coins += 120;
      gems += 10;
      levelProgress += 0.25;

      if (levelProgress >= 1.0) {
        playerLevel++;
        levelProgress -= 1.0;
      }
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

  Future<void> buyShopItem({
    required int coinCost,
    required int gemCost,
    int addCoins = 0,
    int addGems = 0,
    int addHints = 0,
    int? unlockSuit,
  }) async {
    if (coins < coinCost || gems < gemCost) return;

    coins = coins - coinCost + addCoins;
    gems = gems - gemCost + addGems;
    hints += addHints;

    if (unlockSuit != null) {
      ownedSuits.add(unlockSuit);
      equippedSuitIndex = unlockSuit;
    }

    await _save();
  }

  Future<void> equipSuit(int index) async {
    if (ownedSuits.contains(index)) {
      equippedSuitIndex = index;
      await _save();
    }
  }

  Future<bool> claimDailyBonus() async {
    if (dailyClaimedToday) return false;

    dailyClaimedToday = true;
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

    await _save();
  }
}
