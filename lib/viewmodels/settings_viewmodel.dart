import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Theme and language choice, saved on the device.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._preferences)
      : _themeMode = ThemeMode.values.firstWhere(
          (mode) => mode.name == _preferences.getString(_themeKey),
          orElse: () => ThemeMode.system,
        ),
        _locale = Locale(_preferences.getString(_languageKey) ?? 'en');

  static const _themeKey = 'themeMode';
  static const _languageKey = 'languageCode';

  final SharedPreferences _preferences;
  ThemeMode _themeMode;
  Locale _locale;

  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _preferences.setString(_themeKey, mode.name);
  }

  Future<void> setLanguage(String languageCode) async {
    _locale = Locale(languageCode);
    notifyListeners();
    await _preferences.setString(_languageKey, languageCode);
  }
}
