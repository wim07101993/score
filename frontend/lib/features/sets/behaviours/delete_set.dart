import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';

class DeleteSet({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase db,
  required final SetPosters posters,
}) extends Behaviour<String, void> {
  @override
  String get description => 'deleting a set';

  @override
  Future<void> action(String setId, BehaviourTrack? track) async {
    track?.addAttribute('set', setId);
    await api.deleteSet(setId);
    await db.remove(setId);
    await posters.remove(setId);
  }
}
