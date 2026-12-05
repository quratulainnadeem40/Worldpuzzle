import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PlanetInfo {
  final String id;
  final String name;
  final String subtitle;
  final int totalLevels;
  final String puzzleType; // 'jigsaw' or 'maze'
  final int accentColorValue;

  const PlanetInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.totalLevels,
    required this.puzzleType,
    required this.accentColorValue,
  });
}

class GameState extends ChangeNotifier {
  static const _storageKey = 'world_puzzle_live_state_v1';

  static const List<PlanetInfo> planets = [
    PlanetInfo(id: 'earth', name: 'Earth', subtitle: 'Green & Blue World', totalLevels: 8, puzzleType: 'jigsaw', accentColorValue: 0xFF22C55E),
    PlanetInfo(id: 'mars', name: 'Mars', subtitle: 'Red Rover Canyon', totalLevels: 8, puzzleType: 'maze', accentColorValue: 0xFFEA580C),
    PlanetInfo(id: 'ice', name: 'Ice', subtitle: 'Glacier Igloo Peaks', totalLevels: 8, puzzleType: 'jigsaw', accentColorValue: 0xFF38BDF8),
    PlanetInfo(id: 'desert', name: 'Desert', subtitle: 'Golden Pyramid Sands', totalLevels: 8, puzzleType: 'maze', accentColorValue: 0xFFEAB308),
    PlanetInfo(id: 'magic', name: 'Magic', subtitle: 'Crystal Castle Sky', totalLevels: 8, puzzleType: 'jigsaw', accentColorValue: 0xFFA855F7),
    PlanetInfo(id: 'jungle', name: 'Jungle', subtitle: 'Emerald Waterfall', totalLevels: 8, puzzleType: 'maze', accentColorValue: 0xFF10B981),
    PlanetInfo(id: 'galaxy', name: 'Galaxy', subtitle: 'Nebula Orbit Station', totalLevels: 8, puzzleType: 'jigsaw', accentColorValue: 0xFF6366F1),
    PlanetInfo(id: 'crystal', name: 'Crystal', subtitle: 'Prism Cavern Core', totalLevels: 8, puzzleType: 'maze', accentColorValue: 0xFFEC4899),
  ];

  String playerName = 'Player_01';
  int playerLevel = 5;
  int currentXp = 120;
  int xpForNextLevel = 300;
  int coins = 12540;
  int gems = 250;
  bool soundEnabled = true;
  bool musicEnabled = true;
  bool vibrationEnabled = true;
  String lastDailyClaimDate = '';

  // Map<planetId, List<int starsPerLevel (length 8, 0..3)>>
  Map<String, List<int>> starsByPlanet = {
    for (final p in planets) p.id: List<int>.filled(8, 0),
  };

  bool get canClaimDailyReward {
    final today = _todayKey();
    return lastDailyClaimDate != today;
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  int planetEarnedStars(String planetId) {
    final list = starsByPlanet[planetId] ?? const [];
    return list.fold(0, (sum, s) => sum + s);
  }

  int planetMaxStars(String planetId) => 8 * 3;

  int get totalEarnedStars {
    int total = 0;
    for (final p in planets) {
      total += planetEarnedStars(p.id);
    }
    return total;
  }

  Future<void> loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return;

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      playerName = map['playerName'] as String? ?? playerName;
      playerLevel = map['playerLevel'] as int? ?? playerLevel;
      currentXp = map['currentXp'] as int? ?? currentXp;
      xpForNextLevel = map['xpForNextLevel'] as int? ?? xpForNextLevel;
      coins = map['coins'] as int? ?? coins;
      gems = map['gems'] as int? ?? gems;
      soundEnabled = map['soundEnabled'] as bool? ?? soundEnabled;
      musicEnabled = map['musicEnabled'] as bool? ?? musicEnabled;
      vibrationEnabled = map['vibrationEnabled'] as bool? ?? vibrationEnabled;
      lastDailyClaimDate = map['lastDailyClaimDate'] as String? ?? '';

      final rawStars = map['starsByPlanet'] as Map<String, dynamic>?;
      if (rawStars != null) {
        for (final p in planets) {
          final arr = (rawStars[p.id] as List<dynamic>?)
              ?.map((e) => (e as num).toInt().clamp(0, 3))
              .toList();
          if (arr != null && arr.length == 8) {
            starsByPlanet[p.id] = arr;
          }
        }
      }
      notifyListeners();
    } catch (_) {
      // Fallback to safe defaults if corrupted
    }
  }

  Future<void> _saveToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'playerName': playerName,
        'playerLevel': playerLevel,
        'currentXp': currentXp,
        'xpForNextLevel': xpForNextLevel,
        'coins': coins,
        'gems': gems,
        'soundEnabled': soundEnabled,
        'musicEnabled': musicEnabled,
        'vibrationEnabled': vibrationEnabled,
        'lastDailyClaimDate': lastDailyClaimDate,
        'starsByPlanet': starsByPlanet,
      }),
    );
  }

  void addXp(int amount) {
    currentXp += amount;
    while (currentXp >= xpForNextLevel) {
      currentXp -= xpForNextLevel;
      playerLevel += 1;
      xpForNextLevel = (xpForNextLevel * 1.2).round();
      coins += 250;
      gems += 10;
    }
    notifyListeners();
    _saveToStorage();
  }

  bool claimDailyReward() {
    if (!canClaimDailyReward) return false;
    lastDailyClaimDate = _todayKey();
    coins += 500;
    gems += 25;
    addXp(60);
    notifyListeners();
    _saveToStorage();
    return true;
  }

  bool buyGemPackWithCoins() {
    if (coins < 1000) return false;
    coins -= 1000;
    gems += 30;
    notifyListeners();
    _saveToStorage();
    return true;
  }

  void completeLevel({
    required String planetId,
    required int levelIndex, // 0..7
    required int starsEarned, // 1..3
  }) {
    final list = List<int>.from(starsByPlanet[planetId] ?? List.filled(8, 0));
    final previousStars = list[levelIndex];
    final newBest = starsEarned > previousStars ? starsEarned : previousStars;
    list[levelIndex] = newBest;
    starsByPlanet[planetId] = list;

    final starDelta = (newBest - previousStars).clamp(0, 3);
    coins += 150 + (starDelta * 75);
    gems += 5 + (starDelta * 3);
    addXp(50 + (starDelta * 25));

    notifyListeners();
    _saveToStorage();
  }

  void updateSettings({
    bool? sound,
    bool? music,
    bool? vibration,
    String? nickname,
  }) {
    if (sound != null) soundEnabled = sound;
    if (music != null) musicEnabled = music;
    if (vibration != null) vibrationEnabled = vibration;
    if (nickname != null && nickname.trim().isNotEmpty) {
      playerName = nickname.trim();
    }
    notifyListeners();
    _saveToStorage();
  }

  Future<void> resetAllProgress() async {
    playerName = 'Player_01';
    playerLevel = 5;
    currentXp = 120;
    xpForNextLevel = 300;
    coins = 12540;
    gems = 250;
    lastDailyClaimDate = '';
    starsByPlanet = {
      for (final p in planets) p.id: List<int>.filled(8, 0),
    };
    notifyListeners();
    await _saveToStorage();
  }
}