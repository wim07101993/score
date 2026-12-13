import 'package:material_ui/material_ui.dart';

const appSeedColor = Color(0xFF3B5BA5);

ThemeData appTheme(Brightness brightness) {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: appSeedColor,
      brightness: brightness,
    ),
    useMaterial3: true,
  );
}
