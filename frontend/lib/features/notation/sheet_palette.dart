import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

@immutable
class const SheetPalette({
  required final Color paper,

  required final Color ink,

  required final Color fadedInk,
}) {
  factory SheetPalette.lamp({
    required double brightness,
    double warmth = 0,
  }) {
    final lamp = brightness.clamp(dimmest, full);
    final warm = warmth.clamp(0.0, 1.0);
    final grey = _greyGiving(lamp);

    Color shift(double r, double g, double b) => Color.fromARGB(
      255,
      (grey + r * warm).round().clamp(0, 255),
      (grey + g * warm).round().clamp(0, 255),
      (grey + b * warm).round().clamp(0, 255),
    );

    Color inkAt(double r, double g, double b) => Color.fromARGB(
      255,
      ((r + 9 * warm) * (1 - lamp)).round().clamp(0, 255),
      ((g + 3 * warm) * (1 - lamp)).round().clamp(0, 255),
      ((b - 11 * warm) * (1 - lamp)).round().clamp(0, 255),
    );

    final ink = inkAt(17, 19, 22);
    return SheetPalette(
      paper: shift(9, 0, -26),
      ink: ink,
      fadedInk: ink.withValues(alpha: 0.62 - 0.07 * lamp),
    );
  }

  static const double dimmest = 0.18;

  static const double full = 1.0;

  static const double night = 0.29;
  static const double nightWarmth = 0.3;

  static final light = SheetPalette.lamp(brightness: full);

  static final dark = SheetPalette.lamp(brightness: night, warmth: nightWarmth);

  static double _greyGiving(double luminance) {
    final v = luminance <= 0.0031308
        ? luminance * 12.92
        : 1.055 * math.pow(luminance, 1 / 2.4) - 0.055;
    return (v * 255).clamp(0.0, 255.0);
  }

  static SheetPalette forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  @override
  bool operator ==(Object other) =>
      other is SheetPalette &&
      other.paper == paper &&
      other.ink == ink &&
      other.fadedInk == fadedInk;

  @override
  int get hashCode => Object.hash(paper, ink, fadedInk);
}
