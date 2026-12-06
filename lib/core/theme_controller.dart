import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

/// Which palette the app draws with, and remembering the choice.
///
/// [AppThemeMode.system] follows the phone, so turning the phone dark
/// at sunset turns the app dark too without anybody asking for it.
enum AppThemeMode { system, light, dark }

extension AppThemeModeLabel on AppThemeMode {
  String get label => switch (this) {
    AppThemeMode.system => 'System',
    AppThemeMode.light => 'Light',
    AppThemeMode.dark => 'Dark',
  };
}

class ThemeController extends ChangeNotifier {
  // A private field cannot be an initializing formal in Dart.
  // ignore: prefer_initializing_formals
  ThemeController({AppThemeMode mode = AppThemeMode.system}) : _mode = mode;

  static const _key = 'wisp.theme';

  AppThemeMode _mode;
  AppThemeMode get mode => _mode;

  /// What the phone itself is set to. Kept here rather than read from a
  /// context so the palette can be settled before the first frame.
  Brightness _platform = Brightness.light;

  bool get isDark => switch (_mode) {
    AppThemeMode.system => _platform == Brightness.dark,
    AppThemeMode.light => false,
    AppThemeMode.dark => true,
  };

  /// Reads the saved choice. Falls back to following the phone, which
  /// is the right answer when there is nothing saved and also when the
  /// store cannot be read at all.
  static Future<ThemeController> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      final mode = AppThemeMode.values
          .where((m) => m.name == saved)
          .firstOrNull;
      return ThemeController(mode: mode ?? AppThemeMode.system);
    } catch (_) {
      return ThemeController();
    }
  }

  Future<void> setMode(AppThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    _apply();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, mode.name);
    } catch (_) {
      // A choice that does not survive a restart still beats a crash.
    }
  }

  /// Called when the phone's own light/dark setting changes.
  void platformBrightnessChanged(Brightness brightness) {
    if (brightness == _platform) return;
    _platform = brightness;
    if (_mode == AppThemeMode.system) {
      _apply();
      notifyListeners();
    }
  }

  /// Settles the palette without notifying, for use before the first
  /// frame is built.
  void prime(Brightness platform) {
    _platform = platform;
    _apply();
  }

  void _apply() => KColors.palette = isDark ? kDarkPalette : kLightPalette;
}
