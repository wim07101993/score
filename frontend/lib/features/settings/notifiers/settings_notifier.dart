import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/annotations/pencil_color.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:score/notifiers/store_notifier.dart';

class const DeviceSettings({
  required final ThemeMode themeMode,
  required final Map<Brightness, PageLook> looks,
  required final bool hideEmptyParts,
  required final SheetLayout sheetLayout,
  required final PencilColor pencilColor,

  /// Whether scores can be played back on this device.
  required final bool playback,
}) {
  PageLook pageLook(Brightness brightness) {
    return looks[brightness] ?? defaultPageLook(brightness);
  }

  bool isPageLookDefault(Brightness brightness) =>
      pageLook(brightness) == defaultPageLook(brightness);
}

class SettingsNotifier({
  required final SettingsStore store,
}) extends StreamNotifier<DeviceSettings> {
  this
    : super(
        initial: DeviceSettings(
          themeMode: ThemeMode.system,
          looks: {
            for (final brightness in Brightness.values)
              brightness: defaultPageLook(brightness),
          },
          hideEmptyParts: false,
          sheetLayout: const SheetLayout(),
          pencilColor: PencilColor.plain,
          playback: false,
        ),
      ) {
    follow(
      store
          .watch(themeModeKey)
          .map(
            (stored) => DeviceSettings(
              themeMode: readThemeMode(stored),
              looks: value.looks,
              hideEmptyParts: value.hideEmptyParts,
              sheetLayout: value.sheetLayout,
              pencilColor: value.pencilColor,
              playback: value.playback,
            ),
          ),
    );
    follow(
      store
          .watch(hideEmptyPartsKey)
          .map(
            (stored) => DeviceSettings(
              themeMode: value.themeMode,
              looks: value.looks,
              hideEmptyParts: readHideEmptyParts(stored),
              sheetLayout: value.sheetLayout,
              pencilColor: value.pencilColor,
              playback: value.playback,
            ),
          ),
    );
    follow(
      store
          .watch(sheetLayoutKey)
          .map(
            (stored) => DeviceSettings(
              themeMode: value.themeMode,
              looks: value.looks,
              hideEmptyParts: value.hideEmptyParts,
              sheetLayout: readSheetLayout(stored),
              pencilColor: value.pencilColor,
              playback: value.playback,
            ),
          ),
    );
    follow(
      store
          .watch(pencilColorKey)
          .map(
            (stored) => DeviceSettings(
              themeMode: value.themeMode,
              looks: value.looks,
              hideEmptyParts: value.hideEmptyParts,
              sheetLayout: value.sheetLayout,
              pencilColor: readPencilColor(stored),
              playback: value.playback,
            ),
          ),
    );
    follow(
      store
          .watch(playbackKey)
          .map(
            (stored) => DeviceSettings(
              themeMode: value.themeMode,
              looks: value.looks,
              hideEmptyParts: value.hideEmptyParts,
              sheetLayout: value.sheetLayout,
              pencilColor: value.pencilColor,
              playback: readPlayback(stored),
            ),
          ),
    );
    for (final brightness in Brightness.values) {
      follow(
        store
            .watch(pageLookKey(brightness))
            .map(
              (stored) => DeviceSettings(
                themeMode: value.themeMode,
                looks: {
                  ...value.looks,
                  brightness: readPageLook(brightness, stored),
                },
                hideEmptyParts: value.hideEmptyParts,
                sheetLayout: value.sheetLayout,
                pencilColor: value.pencilColor,
                playback: value.playback,
              ),
            ),
      );
    }
  }
}
