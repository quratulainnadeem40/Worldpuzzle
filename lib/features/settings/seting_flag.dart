abstract final class SettingsFlags {
  static bool soundEnabled(dynamic settingsState) {
    if (settingsState is Map) {
      final val = settingsState['soundEnabled'] ?? settingsState['sound'];
      if (val is bool) return val;
    }
    try {
      final dynamic v = settingsState?.soundEnabled;
      if (v is bool) return v;
    } catch (_) {}
    return true;
  }

  static bool hapticsEnabled(dynamic settingsState) {
    if (settingsState is Map) {
      final val =
          settingsState['hapticsEnabled'] ?? settingsState['vibrationEnabled'];
      if (val is bool) return val;
    }
    try {
      final dynamic v = settingsState?.hapticsEnabled;
      if (v is bool) return v;
    } catch (_) {}
    try {
      final dynamic v = settingsState?.vibrationEnabled;
      if (v is bool) return v;
    } catch (_) {}
    return true;
  }
}