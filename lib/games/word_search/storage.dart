import 'package:shared_preferences/shared_preferences.dart';

/// Isolated `wse_` persistence for Word Search Explorer.
class WordSearchStore {
  WordSearchStore._();

  static const String _prefix = 'wse_';
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static int get unlockedLevel =>
      (_prefs?.getInt('${_prefix}unlocked_level') ?? 1).clamp(1, 9999);

  static Future<void> setUnlockedLevel(int level) async {
    await init();
    if (level > unlockedLevel) {
      await _prefs?.setInt('${_prefix}unlocked_level', level);
    }
  }

  static int get currentLevel =>
      (_prefs?.getInt('${_prefix}current_level') ?? 1).clamp(1, 9999);

  static Future<void> setCurrentLevel(int level) async {
    await init();
    await _prefs?.setInt('${_prefix}current_level', level);
  }

  static int get coins => _prefs?.getInt('${_prefix}coins') ?? 150;

  static Future<void> setCoins(int value) async {
    await init();
    await _prefs?.setInt('${_prefix}coins', value.clamp(0, 9999999));
  }

  static bool get soundEnabled => _prefs?.getBool('${_prefix}sound') ?? true;

  static Future<void> setSoundEnabled(bool enabled) async {
    await init();
    await _prefs?.setBool('${_prefix}sound', enabled);
  }
}
