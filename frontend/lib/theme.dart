import 'package:flutter/material.dart';

ThemeData appTheme(Brightness brightness) {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF3B5BA5),
      brightness: brightness,
    ),
    useMaterial3: true,
  );
}
