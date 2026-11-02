import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController {
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);

  static bool get isDark => themeMode.value == ThemeMode.dark;

  static const String _prefKey = '777_messenger_theme_is_dark';

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDarkPref = prefs.getBool(_prefKey) ?? true;
      themeMode.value = isDarkPref ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      themeMode.value = ThemeMode.dark;
    }
  }

  static Future<void> toggleTheme() async {
    final next = themeMode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    themeMode.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, next == ThemeMode.dark);
    } catch (_) {}
  }
}

