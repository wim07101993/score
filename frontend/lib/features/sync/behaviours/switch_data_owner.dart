import 'package:behaviour/behaviour.dart';
import 'package:score/features/auth/storage/data_owner_store.dart';
import 'package:score/features/sync/behaviours/forget_sets_and_collections.dart';

class SwitchDataOwner({
  super.monitor,
  required final DataOwnerStore owners,
  required final ForgetSetsAndCollections forget,
}) extends Behaviour<String, void> {
  @override
  String get description => "making the data on this device the user's";

  @override
  Future<void> action(String subject, BehaviourTrack? track) async {
    final owner = await owners.owner();
    if (owner == subject) {
      return;
    }
    if (owner != null) {
      await forget.action(track);
    }
    await owners.keepOwner(subject);
  }
}
