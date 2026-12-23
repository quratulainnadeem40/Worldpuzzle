import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists the whole save as one JSON document. The game is small enough
/// that this is simpler and safer than juggling dozens of keys.
class SaveStore {
  SaveStore(this._prefs);

  static const _key = 'teatilt.save.v1';

  final SharedPreferences _prefs;

  static Future<SaveStore> open() async => SaveStore(await SharedPreferences.getInstance());

  Map<String, dynamic>? read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } on FormatException {
      // A corrupted save should never brick the game. Start fresh instead.
      return null;
    }
  }

  Future<void> write(Map<String, dynamic> data) => _prefs.setString(_key, jsonEncode(data));

  Future<void> clear() => _prefs.remove(_key);
}
