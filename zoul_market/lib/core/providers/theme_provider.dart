import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// مزود المظهر - يتحكم في وضع السمة (فاتح/داكن/تلقائي)
class ThemeProvider extends ChangeNotifier {
  static const String _key = 'theme_mode';
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  ThemeProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key) ?? 'system';
    _themeMode = _fromString(value);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _toString(mode));
  }

  String get currentLabel {
    switch (_themeMode) {
      case ThemeMode.system: return 'تلقائي';
      case ThemeMode.light: return 'فاتح';
      case ThemeMode.dark: return 'داكن';
    }
  }

  static ThemeMode _fromString(String value) {
    switch (value) {
      case 'light': return ThemeMode.light;
      case 'dark': return ThemeMode.dark;
      default: return ThemeMode.system;
    }
  }

  static String _toString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light: return 'light';
      case ThemeMode.dark: return 'dark';
      case ThemeMode.system: return 'system';
    }
  }
}
