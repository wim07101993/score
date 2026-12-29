import 'package:behaviour/behaviour.dart';
import 'package:score/features/notation/annotations/pencil_color.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';

class SetPencilColor({
  super.monitor,
  required final SettingsStore store,
}) extends Behaviour<PencilColor, void> {
  @override
  String get description => 'set pencil color';

  @override
  Future<void> action(PencilColor input, BehaviourTrack? track) async {
    track?.addAttribute('color', input.name);
    await store.write(pencilColorKey, pencilColorToStore(input));
  }
}
