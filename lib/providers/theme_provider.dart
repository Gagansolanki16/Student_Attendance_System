import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  // Default to light mode
  ThemeMode _themeMode = ThemeMode.light;

  // Getter to check the current theme
  ThemeMode get themeMode => _themeMode;

  // Getter to easily check if we are in dark mode
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  // Method to toggle the theme
  void toggleTheme(bool isDark) {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    
    // Notify all listeners (the app) that the theme has changed
    notifyListeners();
  }
}