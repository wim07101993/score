import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/behaviours/get_set.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';

/// Takes the poster of a set down: on the server, and then off this device.
class DeleteSetPoster({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase db,
  required final SetPosters posters,
  required final FetchSet fetch,
}) extends Behaviour<String, ScoreSet> {
  @override
  String get description => 'taking the poster of a set down';

  @override
  Future<ScoreSet> action(String setId, BehaviourTrack? track) async {
    track?.addAttribute('set', setId);
    await api.deletePoster(setId);
    await posters.remove(setId);

    final updated = await db.updateExisting(
      setId,
      (current) => current.copyWith(hasPoster: false),
    );
    return updated ??
        await fetch.action(setId, track) ??
        (throw Exception('failed to read back the set which was just changed'));
  }
}
