import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final prefsRepositoryProvider = Provider<PrefsRepository>((ref) {
  return const PrefsRepository();
});

class PrefsRepository {
  static const String _darkModeKey = 'dark_mode';
  static const String _lastOpenedAtKey = 'last_opened_at';

  const PrefsRepository();

  Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_darkModeKey) ?? false;
  }

  Future<void> setDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, value);
  }

  Future<DateTime?> getLastOpenedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastOpenedAtKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> updateLastOpenedAt([DateTime? timestamp]) async {
    final prefs = await SharedPreferences.getInstance();
    final value = (timestamp ?? DateTime.now()).toIso8601String();
    await prefs.setString(_lastOpenedAtKey, value);
  }
}
