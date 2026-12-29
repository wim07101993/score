import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';

class const UpdateSetEntryScoreParams({
  required final String setId,
  required final String entryId,
});

/// Has a set play the newest version of a score, for everybody it is shared
/// with. Only its owner can.
class UpdateSetEntryScore({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase db,
}) extends Behaviour<UpdateSetEntryScoreParams, void> {
  @override
  String get description => 'update set entry score';

  @override
  Future<void> action(
    UpdateSetEntryScoreParams input,
    BehaviourTrack? track,
  ) async {
    track?.addAttribute('set', input.setId);
    final updated = await api.updateEntryScore(input.setId, input.entryId);
    await db.updateExisting(
      input.setId,
      (set) => set.copyWith(
        entries: [
          for (final entry in set.entries)
            if (entry.id == input.entryId) updated else entry,
        ],
      ),
    );
  }
}
