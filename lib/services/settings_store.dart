import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

/// Persists the two backend URLs on the phone (shared_preferences).
class SettingsStore {
  static const _k1 = 'backend1_url';
  static const _k2 = 'backend2_url';

  Future<(String, String)> load() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      prefs.getString(_k1) ?? AppConfig.backend1Default,
      prefs.getString(_k2) ?? AppConfig.backend2Default,
    );
  }

  Future<void> save(String backend1, String backend2) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k1, backend1.trim());
    await prefs.setString(_k2, backend2.trim());
  }
}
