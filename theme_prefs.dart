import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemePrefs {
  static const _key = 'app_theme_mode';
  static const _darkValue = 'dark';
  static const _lightValue = 'light';

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  /// Loads the saved theme mode. Returns `true` for dark mode (default) and
  /// `false` for light mode.
  static Future<bool> loadThemeMode() async {
    try {
      final value = await _storage.read(key: _key);
      return value != _lightValue;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }

  /// Persists the user's theme mode (`'dark'` or `'light'`) via Android Keystore.
  static Future<void> saveThemeMode(bool isDarkMode) async {
    try {
      await _storage.write(
        key: _key,
        value: isDarkMode ? _darkValue : _lightValue,
      );
    } on MissingPluginException {
      // Ignored in unit/widget test environments without platform channels.
    } on PlatformException {
      // Ignored if keystore is unavailable in test host.
    }
  }
}