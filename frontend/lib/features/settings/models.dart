import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';

typedef PageLook = ({double brightness, double warmth});

const themeModeKey = 'theme_mode';

const hideEmptyPartsKey = 'hide_empty_parts';

String pageLookKey(Brightness brightness) => 'page_look_${brightness.name}';

String? themeModeToStore(ThemeMode mode) =>
    mode == ThemeMode.system ? null : mode.name;

ThemeMode readThemeMode(String? stored) {
  for (final mode in ThemeMode.values) {
    if (mode.name == stored) {
      return mode;
    }
  }
  return ThemeMode.system;
}

String? hideEmptyPartsToStore(bool hide) => hide ? 'true' : null;

bool readHideEmptyParts(String? stored) => stored == 'true';

String? pageLookToStore(Brightness brightness, PageLook look) =>
    look == defaultPageLook(brightness)
    ? null
    : '${look.brightness},${look.warmth}';

PageLook readPageLook(Brightness brightness, String? stored) {
  final fallback = defaultPageLook(brightness);
  final parts = stored?.split(',') ?? const [];
  if (parts.length != 2) {
    return fallback;
  }
  final lit = double.tryParse(parts.first);
  final warmth = double.tryParse(parts.last);
  if (lit == null || warmth == null) {
    return fallback;
  }
  return readable((brightness: lit, warmth: warmth));
}

PageLook readable(PageLook look) => (
  brightness: look.brightness.clamp(SheetPalette.dimmest, SheetPalette.full),
  warmth: look.warmth.clamp(0.0, 1.0),
);

PageLook defaultPageLook(Brightness brightness) => brightness == Brightness.dark
    ? (brightness: SheetPalette.night, warmth: SheetPalette.nightWarmth)
    : (brightness: SheetPalette.full, warmth: 0.0);
