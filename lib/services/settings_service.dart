import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;
  SettingsService._internal();

  static SettingsService get instance => _instance;

  SharedPreferences? _prefs;
  
  // Settings keys
  static const String _themeKey = 'theme_mode';
  static const String _themeModeMigratedKey = 'theme_mode_migrated_to_system';
  static const String _languageKey = 'language';

  // Default values
  ThemeMode _themeMode = ThemeMode.system;
  Locale _locale = const Locale('en');

  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _loadSettings();
  }

  void _loadSettings() {
    final hasMigratedThemeMode = _prefs?.getBool(_themeModeMigratedKey) ?? false;

    if (!hasMigratedThemeMode) {
      _themeMode = ThemeMode.system;
      _prefs?.setString(_themeKey, 'system');
      _prefs?.setBool(_themeModeMigratedKey, true);
    } else {
    // Load theme mode
      final themeString = _prefs?.getString(_themeKey) ?? 'system';
      switch (themeString) {
        case 'light':
          _themeMode = ThemeMode.light;
          break;
        case 'dark':
          _themeMode = ThemeMode.dark;
          break;
        default:
          _themeMode = ThemeMode.system;
          break;
      }
    }

    // Load language
    final langCode = _prefs?.getString(_languageKey) ?? 'en';
    _locale = Locale(langCode);

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs?.setString(_themeKey, value);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    final nextMode = switch (_themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    await setThemeMode(nextMode);
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    await _prefs?.setString(_languageKey, locale.languageCode);
    notifyListeners();
  }

  Future<void> setLanguage(String languageCode) async {
    await setLocale(Locale(languageCode));
  }
}
