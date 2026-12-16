import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/behaviours/refresh_set_poster.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/set_posters.dart';

/// The picture of the poster of a set, brought up to date with the set first
/// when it can be.
///
/// The picture kept is shown even when it could not be brought up to date: a
/// poster from before the last change to the set is still the gig's poster
/// more often than not, and the stage is where there is no network.
class GetSetPoster({
  super.monitor,
  required final SetPosters posters,
  required final RefreshSetPoster refresh,
}) extends Behaviour<ScoreSet, Uint8List?> {
  @override
  String get description => 'reading the poster of a set';

  @override
  Future<Uint8List?> action(ScoreSet set, BehaviourTrack? track) async {
    track?.addAttribute('set', set.id);
    if (!set.hasPoster) {
      return null;
    }
    // Its failure is in its own track; what is kept is shown regardless.
    await refresh(set);
    return await posters.read(set.id);
  }
}
