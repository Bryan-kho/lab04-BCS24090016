import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the user's Light/Dark theme preference in Android Keystore.
class ThemePrefs {
  static const _storage = FlutterSecureStorage();
  static const _key = 'app_theme_mode';

  /// Loads saved theme mode at startup (defaults to dark = true).
  static Future<bool> loadThemeMode() async {
    final value = await _storage.read(key: _key);
    return value != 'light';
  }

  /// Persists 'dark' or 'light' in Android Keystore.
  static Future<void> saveThemeMode(bool isDarkMode) async {
    await _storage.write(
      key: _key,
      value: isDarkMode ? 'dark' : 'light',
    );
  }
}