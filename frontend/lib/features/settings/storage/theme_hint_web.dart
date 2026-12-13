import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

const _key = 'score-theme-mode';

ThemeMode platformRememberedThemeMode() {
  try {
    return switch (web.window.localStorage.getItem(_key)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  } catch (_) {
    return ThemeMode.system;
  }
}

void platformRememberThemeMode(ThemeMode mode) {
  try {
    if (mode == ThemeMode.system) {
      web.window.localStorage.removeItem(_key);
    } else {
      web.window.localStorage.setItem(_key, mode.name);
    }
  } catch (_) {}
}
