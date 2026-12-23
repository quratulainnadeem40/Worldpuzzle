import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Isolated `g2048_` persistence for 2048 Original.
class Game2048Store {
  Game2048Store._();

  static const String _prefix = 'g2048_';
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static int get unlockedLevel =>
      (_prefs?.getInt('${_prefix}unlocked_level') ?? 1).clamp(1, 999);

  static Future<void> setUnlockedLevel(int level) async {
    await init();
    if (level > unlockedLevel) {
      await _prefs?.setInt('${_prefix}unlocked_level', level);
    }
  }

  static int get currentLevel =>
      (_prefs?.getInt('${_prefix}current_level') ?? 1).clamp(1, 999);

  static Future<void> setCurrentLevel(int level) async {
    await init();
    await _prefs?.setInt('${_prefix}current_level', level);
  }

  static int bestScoreForSize(int gridSize) =>
      _prefs?.getInt('${_prefix}best_${gridSize}x$gridSize') ?? 0;

  static Future<void> updateBestScore(int gridSize, int score) async {
    await init();
    if (score > bestScoreForSize(gridSize)) {
      await _prefs?.setInt('${_prefix}best_${gridSize}x$gridSize', score);
    }
  }

  static bool isLevelCleared(int level) =>
      _prefs?.getBool('${_prefix}cleared_$level') ?? false;

  static Future<void> markLevelCleared(int level) async {
    await init();
    await _prefs?.setBool('${_prefix}cleared_$level', true);
  }

  static bool get soundEnabled => _prefs?.getBool('${_prefix}sound') ?? true;

  static Future<void> setSoundEnabled(bool enabled) async {
    await init();
    await _prefs?.setBool('${_prefix}sound', enabled);
  }

  static Board2048State? loadSavedBoard(int keyId) {
    final raw = _prefs?.getString('${_prefix}board_$keyId');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Board2048State.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  static Future<void> saveBoard(int keyId, Board2048State state) async {
    await init();
    await _prefs?.setString('${_prefix}board_$keyId', jsonEncode(state.toJson()));
  }

  static Future<void> clearSavedBoard(int keyId) async {
    await init();
    await _prefs?.remove('${_prefix}board_$keyId');
  }
}
