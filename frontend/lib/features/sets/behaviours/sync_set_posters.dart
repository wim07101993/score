import 'package:behaviour/behaviour.dart';
import 'package:flutter_fox_logging/flutter_fox_logging.dart';
import 'package:score/features/sets/behaviours/get_set_poster.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_database.dart';

/// Brings the pictures of the posters on this device in line with the sets on
/// it: the ones a set names and this device has not kept are fetched, and the
/// ones no set names any more are forgotten.
///
/// It runs after every sync of the sets, because a poster has to be on the
/// device before the gig rather than when the set is opened at it: the set
/// list shows every poster, and the stage is where there is no network. A
/// poster that is already here is not fetched again — the set names it by
/// digest, so being here is being up to date — which makes a sync in which no
/// poster changed cost nothing more than reading a directory.
///
/// A poster that cannot be fetched is left for the next sync rather than
/// failing this one: the sets themselves are already in, and they are what is
/// played from.
class SyncSetPosters({
  super.monitor,
  required final Logger logger,
  required final SetsDatabase db,
  required final SetPosters posters,
  required final GetSetPoster getPoster,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'keeping the posters of the sets on this device';

  @override
  Future<void> action(BehaviourTrack? track) async {
    final sets = await db.getAll();
    final named = {
      for (final set in sets)
        if (set.poster case final poster?) set.id: poster.digest,
    };

    for (final kept in await posters.kept()) {
      if (named[kept.setId] != kept.digest) {
        await posters.remove(kept.setId);
      }
    }

    for (final set in sets) {
      if (set.poster == null) continue;
      try {
        await getPoster.action(set, track);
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
