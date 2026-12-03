import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';

/// Language and theme, saved in shared_preferences.
/// Loaded BEFORE runApp so the first frame already has the right theme and
/// text direction (no flash of the wrong language).
class SettingsProvider extends ChangeNotifier {
  SettingsProvider._(this._prefs, this._locale, this._themeMode);

  static const _keyLocale = 'settings.locale';
  static const _keyTheme = 'settings.theme';

  final SharedPreferences _prefs;
  Locale _locale;
  ThemeMode _themeMode;

  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;

  static Future<SettingsProvider> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyLocale);
    // First launch: use the phone's language if the app supports it, else French.
    final device = ui.PlatformDispatcher.instance.locale.languageCode;
    final code = saved ?? (AppConfig.supportedLanguageCodes.contains(device) ? device : 'fr');
    final theme = ThemeMode.values.firstWhere(
      (m) => m.name == prefs.getString(_keyTheme),
      orElse: () => ThemeMode.system,
    );
    return SettingsProvider._(prefs, Locale(code), theme);
  }

  Future<void> setLocale(Locale locale) async {
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
    await _prefs.setString(_keyLocale, locale.languageCode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(_keyTheme, mode.name);
  }

  /// AppBar shortcut: flips between light and dark, based on what is shown now.
  Future<void> toggleTheme(Brightness current) =>
      setThemeMode(current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
}
