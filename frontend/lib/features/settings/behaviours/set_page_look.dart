import 'package:behaviour/behaviour.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';

class const SetPageLookParams({
  required final Brightness brightness,

  final PageLook? look,
});

class SetPageLook({
  super.monitor,
  required final SettingsStore store,
}) extends Behaviour<SetPageLookParams, void> {
  @override
  String get description => 'lighting the page';

  @override
  Future<void> action(SetPageLookParams input, BehaviourTrack? track) async {
    final brightness = input.brightness;
    final look = readable(
      input.look ?? defaultPageLook(brightness),
    );
    await store.write(
      pageLookKey(brightness),
      pageLookToStore(brightness, look),
    );
  }
}
