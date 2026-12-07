import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  int equippedSuitIndex = 0; // 0: White Astro, 1: Golden Nova, 2: Cyber Neon
  int dailyStreakDay = 1;
  bool dailyClaimedToday = false;
  bool ratedApp = false;

  // Map<"planetId_stage", starsEarned (0..3)>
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
    FeedbackService.vibrationEnabled = _prefs.getBool('vibrationEnabled') ?? true;

    final rawStars = _prefs.getString('stageStars');
    if (rawStars != null) {
      final decoded = jsonDecode(rawStars) as Map<String, dynamic>;
      stageStars = decoded.map((k, v) => MapEntry(k, v as int));
    }

    final rawAch = _prefs.getStringList('claimedAchievements');
    if (rawAch != null) claimedAchievements = rawAch.toSet();

    final rawSuits = _prefs.getStringList('ownedSuits');
    if (rawSuits != null) ownedSuits = rawSuits.map(int.parse).toSet();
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
    await _prefs.setStringList('claimedAchievements', claimedAchievements.toList());
    await _prefs.setStringList('ownedSuits', ownedSuits.map((e) => e.toString()).toList());
    notifyListeners();
  }

  int getPlanetCompletedStages(int planetId) {
    int count = 0;
    for (int s = 1; s <= 8; s++) {
      if ((stageStars['${planetId}_$s'] ?? 0) > 0) count++;
    }
    return count;
  }

  int get totalStars => stageStars.values.fold(0, (a, b) => a + b);

  int get unclaimedRewardsCount {
    int count = dailyClaimedToday ? 0 : 1;
    if (totalStars >= 1 && !claimedAchievements.contains('first_star')) count++;
    if (totalStars >= 5 && !claimedAchievements.contains('five_stars')) count++;
    if (getPlanetCompletedStages(1) >= 8 && !claimedAchievements.contains('earth_master')) count++;
    if (coins >= 1500 && !claimedAchievements.contains('rich_astronaut')) count++;
    return count;
  }

  void selectPlanet(int id) {
    selectedPlanetId = id;
    _save();
  }

  Future<void> recordStageWin(int planetId, int stage, int starsEarned) async {
    final key = '${planetId}_$stage';
    final prev = stageStars[key] ?? 0;
    final isFirstClear = prev == 0;
    if (starsEarned > prev) {
      stageStars[key] = starsEarned;
    }
    coins += isFirstClear ? 120 : 30;
    if (isFirstClear) gems += 10;

    levelProgress += isFirstClear ? 0.25 : 0.08;
    if (levelProgress >= 1.0) {
      playerLevel += 1;
      levelProgress -= 1.0;
    }
    await _save();
  }

  Future<bool> useHint() async {
    if (hints > 0) {
      hints--;
      await _save();
      return true;
    } else if (coins >= 100) {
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

  Future<void> claimDailyBonus() async {
    if (dailyClaimedToday) return;
    coins += 200 * dailyStreakDay;
    gems += 15;
    dailyClaimedToday = true;
    if (dailyStreakDay < 7) dailyStreakDay++;
    await _save();
  }

  Future<void> claimAchievement(String id, int reward) async {
    if (claimedAchievements.contains(id)) return;
    claimedAchievements.add(id);
    coins += reward;
    await _save();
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