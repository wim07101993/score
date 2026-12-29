import 'package:behaviour/behaviour.dart';
import 'package:flutter_fox_logging/flutter_fox_logging.dart';
import 'package:score/features/sets/behaviours/get_score_snapshot.dart';
import 'package:score/features/sets/storage/score_snapshots.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/storage/api_exception.dart';

/// Fetches the music of the sets that is not on this device yet, and forgets
/// what no set plays any more.
///
/// It runs after every sync of the sets, as the music has to be here before the
/// gig, and not when it is opened on a stage without a network. What cannot be
/// fetched is left for the next sync.
class SyncScoreSnapshots({
  super.monitor,
  required final Logger logger,
  required final SetsDatabase db,
  required final ScoreSnapshots snapshots,
  required final GetScoreSnapshot getSnapshot,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'sync score snapshots';

  @override
  Future<void> action(BehaviourTrack? track) async {
    final sets = await db.getAll();
    final kept = (await snapshots.digests()).toSet();
    final played = {
      for (final set in sets)
        for (final entry in set.entries) ?entry.scoreDigest,
    };
    for (final digest in kept.difference(played)) {
      await snapshots.remove(digest);
    }

    for (final set in sets) {
      for (final entry in set.entries) {
        final digest = entry.scoreDigest;
        if (digest == null || !kept.add(digest)) {
          continue;
        }
        try {
          await getSnapshot.action(
            GetScoreSnapshotParams(setId: set.id, entry: entry),
            track,
          );
        } catch (error, stackTrace) {
          logger.warning(
            'the music of entry ${entry.id} could not be fetched, it is asked '
            'for again at the next sync',
            error,
            stackTrace,
          );
          if (error is ApiException && error.statusCode == null) {
            // Nothing answers any more, and waiting for that can take a minute
            // for each.
            return;
          }
        }
      }
    }
  }
}
