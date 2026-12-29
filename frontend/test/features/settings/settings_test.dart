import 'package:behaviour/behaviour.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/annotations/pencil_color.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/settings/behaviours/set_hide_empty_parts.dart';
import 'package:score/features/settings/behaviours/set_page_look.dart';
import 'package:score/features/settings/behaviours/set_pencil_color.dart';
import 'package:score/features/settings/behaviours/set_sheet_layout.dart';
import 'package:score/features/settings/behaviours/set_theme_mode.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';

import '../../test_stores.dart';

void main() {
  late Stores store;
  late SetThemeMode setThemeMode;
  late SetPageLook setPageLook;
  late SetHideEmptyParts setHideEmptyParts;
  late SetSheetLayout setSheetLayout;

  setUp(() async {
    store = await Stores.inMemory();
    setThemeMode = SetThemeMode(store: store.settings);
    setPageLook = SetPageLook(store: store.settings);
    setHideEmptyParts = SetHideEmptyParts(store: store.settings);
    setSheetLayout = SetSheetLayout(store: store.settings);
  });

  Future<SettingsNotifier> start() async {
    final settings = SettingsNotifier(store: store.settings);
    addTearDown(settings.dispose);
    await settings.ready;
    return settings;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a device that has never been asked follows the system', () async {
    expect((await start()).value.themeMode, ThemeMode.system);
  });

  test('what was chosen is what is found at the next start', () async {
    await setThemeMode.action(ThemeMode.dark, null);

    expect((await start()).value.themeMode, ThemeMode.dark);
  });

  test(
    'going back to the system stores nothing rather than the word for it',
    () async {
      await setThemeMode.action(ThemeMode.light, null);
      await setThemeMode.action(ThemeMode.system, null);

      expect(await store.settings.read('theme_mode'), isNull);
      expect((await start()).value.themeMode, ThemeMode.system);
    },
  );

  test('the app is told, so the theme can change under it', () async {
    final settings = await start();
    var told = 0;
    settings.addListener(() => told++);

    await setThemeMode.action(ThemeMode.dark, null);
    await settle();
    expect(told, 1);
    expect(settings.value.themeMode, ThemeMode.dark);
  });

  test(
    'a stored value nobody can read is the system, not a broken app',
    () async {
      await store.settings.write('theme_mode', 'midnight');

      expect((await start()).value.themeMode, ThemeMode.system);
    },
  );

  test('a behaviour that fails says so rather than throwing', () async {
    final failing = SetThemeMode(store: store.settings);
    await store.databases.data.close();

    expect(await failing(ThemeMode.dark), isA<Failed<void>>());
  });

  group('hiding empty parts', () {
    test('is off on a device that has never been asked', () async {
      expect((await start()).value.hideEmptyParts, isFalse);
    });

    test('is found at the next start the way it was left', () async {
      await setHideEmptyParts.action(true, null);
      expect((await start()).value.hideEmptyParts, isTrue);

      await setHideEmptyParts.action(false, null);
      expect((await start()).value.hideEmptyParts, isFalse);
      expect(await store.settings.read('hide_empty_parts'), isNull);
    });

    test('leaves the other settings alone, and they leave it', () async {
      final settings = await start();
      await setThemeMode.action(ThemeMode.dark, null);
      await setHideEmptyParts.action(true, null);
      await settle();
      expect(settings.value.themeMode, ThemeMode.dark);
      expect(settings.value.hideEmptyParts, isTrue);

      await setThemeMode.action(ThemeMode.light, null);
      await setPageLook.action(
        const SetPageLookParams(
          brightness: Brightness.dark,
          look: (brightness: 0.4, warmth: 0.3),
        ),
        null,
      );
      await settle();
      expect(settings.value.hideEmptyParts, isTrue);
    });
  });

  test('the pencil is found again in the colour it was left in', () async {
    final setPencilColor = SetPencilColor(store: store.settings);
    expect((await start()).value.pencilColor, PencilColor.plain);

    await setPencilColor.action(PencilColor.blue, null);
    await setHideEmptyParts.action(true, null);
    final settings = (await start()).value;
    expect(settings.pencilColor, PencilColor.blue);
    expect(settings.hideEmptyParts, isTrue);
  });

  group('the layout of the sheet', () {
    const changed = SheetLayout(
      noteSpacing: 1.2,
      staffSpacing: 0.8,
      lineSpacing: 1.5,
      lyricSize: 1.3,
      chordSize: 1.4,
      measuresPerLine: 4,
      followsPrintedLines: false,
      measureNumbers: MeasureNumbers.everyMeasure,
    );

    test('is found at the next start the way it was left', () async {
      expect((await start()).value.sheetLayout, const SheetLayout());

      await setSheetLayout.action(changed, null);
      expect((await start()).value.sheetLayout, changed);
    });

    test('put back is stored as nothing', () async {
      await setSheetLayout.action(changed, null);
      await setSheetLayout.action(const SheetLayout(), null);

      expect(await store.settings.read('sheet_layout'), isNull);
    });

    test('is not lost when another setting changes', () async {
      final settings = await start();
      await setSheetLayout.action(changed, null);
      await setHideEmptyParts.action(true, null);
      await setThemeMode.action(ThemeMode.dark, null);
      await setPageLook.action(
        const SetPageLookParams(
          brightness: Brightness.dark,
          look: (brightness: 0.4, warmth: 0.3),
        ),
        null,
      );
      await settle();

      expect(settings.value.sheetLayout, changed);
      expect(settings.value.hideEmptyParts, isTrue);
    });

    for (final (stored, read) in [
      ('large', const SheetLayout()),
      ('[1, 2]', const SheetLayout()),
      (
        '{"noteSpacing": 40, "lyricSize": "big", "measuresPerLine": 0,'
            ' "measureNumbers": "sometimes"}',
        const SheetLayout(noteSpacing: SheetLayout.largest, measuresPerLine: 1),
      ),
    ]) {
      test('stored as $stored is still a layout', () async {
        await store.settings.write('sheet_layout', stored);

        expect((await start()).value.sheetLayout, read);
      });
    }
  });

  group('the lamp on the page', () {
    test('starts full up in the light and turned down in the dark', () async {
      final settings = await start();

      expect(
        settings.value.pageLook(Brightness.light).brightness,
        SheetPalette.full,
      );
      expect(
        settings.value.pageLook(Brightness.dark).brightness,
        SheetPalette.night,
      );
      expect(settings.value.pageLook(Brightness.light).warmth, 0);
    });

    test('is set for one page without touching the other', () async {
      await setPageLook.action(
        const SetPageLookParams(
          brightness: Brightness.dark,
          look: (brightness: 0.4, warmth: 0.5),
        ),
        null,
      );

      final settings = await start();
      expect(settings.value.pageLook(Brightness.dark).brightness, 0.4);
      expect(
        settings.value.pageLook(Brightness.light).brightness,
        SheetPalette.full,
        reason: 'a lit desk and a dark stage are two different rooms',
      );
    });

    test('is where it was left at the next start', () async {
      await setPageLook.action(
        const SetPageLookParams(
          brightness: Brightness.dark,
          look: (brightness: 0.22, warmth: 0.8),
        ),
        null,
      );

      final reopened = await start();
      expect(
        reopened.value.pageLook(Brightness.dark).brightness,
        closeTo(0.22, 1e-9),
      );
      expect(
        reopened.value.pageLook(Brightness.dark).warmth,
        closeTo(0.8, 1e-9),
      );
    });

    test('cannot be turned below what can be read off', () async {
      await setPageLook.action(
        const SetPageLookParams(
          brightness: Brightness.dark,
          look: (brightness: 0.0, warmth: 3),
        ),
        null,
      );

      final settings = await start();
      expect(
        settings.value.pageLook(Brightness.dark).brightness,
        SheetPalette.dimmest,
      );
      expect(settings.value.pageLook(Brightness.dark).warmth, 1);
    });

    test('put back is stored as nothing, the way it started', () async {
      final settings = await start();
      await setPageLook.action(
        const SetPageLookParams(
          brightness: Brightness.dark,
          look: (brightness: 0.5, warmth: 0.5),
        ),
        null,
      );
      await settle();
      expect(settings.value.isPageLookDefault(Brightness.dark), isFalse);

      await setPageLook.action(
        const SetPageLookParams(brightness: Brightness.dark),
        null,
      );
      await settle();

      expect(settings.value.isPageLookDefault(Brightness.dark), isTrue);
      expect(await store.settings.read('page_look_dark'), isNull);
    });

    test(
      'a stored page nobody can read is the page nobody has touched',
      () async {
        await store.settings.write('page_look_dark', 'dim-ish');

        final settings = await start();
        expect(
          settings.value.pageLook(Brightness.dark).brightness,
          SheetPalette.night,
        );
      },
    );

    test('the page is told, so the sheet follows what is kept', () async {
      final settings = await start();
      var told = 0;
      settings.addListener(() => told++);

      await setPageLook.action(
        const SetPageLookParams(
          brightness: Brightness.dark,
          look: (brightness: 0.4, warmth: 0.3),
        ),
        null,
      );
      await settle();
      expect(told, 1);
      expect(settings.value.pageLook(Brightness.dark).brightness, 0.4);
    });
  });
}
