import 'package:behaviour/behaviour.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:score/features/settings/storage/theme_hint.dart';

class SetThemeMode({
  super.monitor,
  required final SettingsStore store,
}) extends Behaviour<ThemeMode, void> {
  @override
  String get description => 'setting the theme';

  @override
  Future<void> action(ThemeMode input, BehaviourTrack? track) async {
    track?.addAttribute('mode', input.name);
    rememberThemeMode(input);
    await store.write(
      themeModeKey,
      themeModeToStore(input),
    );
  }
}
