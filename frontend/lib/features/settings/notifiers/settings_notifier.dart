import 'package:material_ui/material_ui.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:score/notifiers/store_notifier.dart';

class const DeviceSettings({
  required final ThemeMode themeMode,
  required final Map<Brightness, PageLook> looks,
  required final bool hideEmptyParts,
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
              ),
            ),
      );
    }
  }
}
