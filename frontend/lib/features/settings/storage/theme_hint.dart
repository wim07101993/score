import 'package:material_ui/material_ui.dart';
import 'package:score/features/settings/storage/theme_hint_native.dart'
    if (dart.library.js_interop) 'package:score/features/settings/storage/theme_hint_web.dart';

ThemeMode rememberedThemeMode() => platformRememberedThemeMode();

void rememberThemeMode(ThemeMode mode) => platformRememberThemeMode(mode);
