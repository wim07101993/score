import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/behaviours/get_set.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';

class const DeleteSetEntryParams({
  required final String setId,
  required final String entryId,
});

class DeleteSetEntry({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase db,
  required final FetchSet fetch,
}) extends Behaviour<DeleteSetEntryParams, ScoreSet> {
  @override
  String get description => 'taking a song out of a set';

  @override
  Future<ScoreSet> action(
    DeleteSetEntryParams input,
    BehaviourTrack? track,
  ) async {
    track?.addAttribute('set', input.setId);
    await api.deleteEntry(input.setId, input.entryId);
    final updated = await db.updateExisting(
      input.setId,
      (current) => current.copyWith(
        entries: current.entries
            .where((entry) => entry.id != input.entryId)
            .toList(growable: false),
      ),
    );
    return updated ??
        await fetch.action(input.setId, track) ??
        (throw Exception(
          'failed to read back the set which was just changed',
        ));
  }
}
