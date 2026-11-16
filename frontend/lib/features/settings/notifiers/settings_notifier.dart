import 'package:flutter/material.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:score/notifiers/store_notifier.dart';

class const DeviceSettings({
  required final ThemeMode themeMode,
  required final Map<Brightness, PageLook> looks,
}) {
  PageLook pageLook(Brightness brightness) {
    return looks[brightness] ?? defaultPageLook(brightness);
  }

  bool isPageLookDefault(Brightness brightness) =>
      pageLook(brightness) == defaultPageLook(brightness);
}

/// What this device has been told to prefer, as the store has it.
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
        ),
      ) {
    follow(
      store
          .watch(themeModeKey)
          .map(
            (stored) => DeviceSettings(
              themeMode: readThemeMode(stored),
              looks: value.looks,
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
              ),
            ),
      );
    }
  }
}
