import 'package:behaviour/behaviour.dart';
import 'package:flutter_fox_logging/flutter_fox_logging.dart';
import 'package:score/features/sets/behaviours/refresh_set_poster.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_database.dart';

/// Brings the pictures of the posters on this device in line with the sets on
/// it: the posters of the sets that changed since their picture was kept are
/// asked after again, and the pictures of sets that have no poster any more,
/// or are gone, are forgotten.
///
/// It runs after every sync of the sets, because a poster has to be on the
/// device before the gig rather than when the set is opened at it: the set
/// list shows every poster, and the stage is where there is no network. A set
/// that did not change is not asked about at all, and one that did is asked
/// with the tag of the picture kept, so a sync in which no poster changed
/// sends no picture.
///
/// A poster that cannot be fetched is left for the next sync rather than
/// failing this one: the sets themselves are already in, and they are what is
/// played from.
class SyncSetPosters({
  super.monitor,
  required final Logger logger,
  required final SetsDatabase db,
  required final SetPosters posters,
  required final RefreshSetPoster refresh,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'keeping the posters of the sets on this device';

  @override
  Future<void> action(BehaviourTrack? track) async {
    final sets = await db.getAll();
    final withPoster = {
      for (final set in sets)
        if (set.hasPoster) set.id,
    };

    for (final kept in await posters.kept()) {
      if (!withPoster.contains(kept.setId)) {
        await posters.remove(kept.setId);
      }
    }

    for (final set in sets) {
      if (!set.hasPoster) continue;
      try {
        await refresh.action(set, track);
      } catch (error, stackTrace) {
        logger.warning(
          'the poster of set ${set.id} could not be fetched, it is asked for'
          ' again at the next sync',
          error,
          stackTrace,
        );
      }
    }
  }
}
