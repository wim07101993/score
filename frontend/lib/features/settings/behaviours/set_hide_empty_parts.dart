import 'package:behaviour/behaviour.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';

class SetHideEmptyParts({
  super.monitor,
  required final SettingsStore store,
}) extends Behaviour<bool, void> {
  @override
  String get description => 'set hide empty parts';

  @override
  Future<void> action(bool input, BehaviourTrack? track) async {
    track?.addAttribute('hide', input);
    await store.write(
      hideEmptyPartsKey,
      hideEmptyPartsToStore(input),
    );
  }
}
