import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/annotations/pencil_color.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';

typedef PageLook = ({double brightness, double warmth});

const themeModeKey = 'theme_mode';

const hideEmptyPartsKey = 'hide_empty_parts';

const playbackKey = 'playback';

const pencilColorKey = 'pencil_color';

const sheetLayoutKey = 'sheet_layout';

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

String? playbackToStore(bool isOn) => isOn ? 'true' : null;

bool readPlayback(String? stored) => stored == 'true';

String? pencilColorToStore(PencilColor color) =>
    color == PencilColor.plain ? null : color.name;

PencilColor readPencilColor(String? stored) =>
    PencilColor.values.asNameMap()[stored] ?? PencilColor.plain;

String? sheetLayoutToStore(SheetLayout layout) => layout == const SheetLayout()
    ? null
    : jsonEncode({
        'noteSpacing': layout.noteSpacing,
        'staffSpacing': layout.staffSpacing,
        'lineSpacing': layout.lineSpacing,
        'lyricSize': layout.lyricSize,
        'chordSize': layout.chordSize,
        'measuresPerLine': layout.measuresPerLine,
        'followsPrintedLines': layout.followsPrintedLines,
        'measureNumbers': layout.measureNumbers.name,
      });

/// What of [stored] cannot be read is as if it was never set.
SheetLayout readSheetLayout(String? stored) {
  const fallback = SheetLayout();
  final Object? json;
  try {
    json = jsonDecode(stored ?? '{}');
  } on FormatException {
    return fallback;
  }
  if (json is! Map<String, Object?>) {
    return fallback;
  }
  double share(Object? value) => value is num
      ? value.toDouble().clamp(SheetLayout.smallest, SheetLayout.largest)
      : 1;
  return SheetLayout(
    noteSpacing: share(json['noteSpacing']),
    staffSpacing: share(json['staffSpacing']),
    lineSpacing: share(json['lineSpacing']),
    lyricSize: share(json['lyricSize']),
    chordSize: share(json['chordSize']),
    measuresPerLine: switch (json['measuresPerLine']) {
      final int count => count.clamp(1, SheetLayout.mostMeasuresPerLine),
      _ => null,
    },
    followsPrintedLines: switch (json['followsPrintedLines']) {
      final bool follows => follows,
      _ => fallback.followsPrintedLines,
    },
    measureNumbers:
        MeasureNumbers.values.asNameMap()[json['measureNumbers']] ??
        fallback.measureNumbers,
  );
}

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
