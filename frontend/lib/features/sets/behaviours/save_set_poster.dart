import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/storage/clients.dart';

class const SaveSetPosterParams({
  required final String setId,
  required final Uint8List picture,
});

/// Puts a picture up as the poster of a set: on the server first, and on this
/// device once the server has taken it, the way everything about a set is
/// written.
///
/// The picture is kept here as it was picked, under the tag the server answered
/// with. The server counts the set as changed, and the set is read back for the
/// moment it says: the picture is kept against that moment, so the next sync
/// has nothing to ask about it, and the set is stored only after that, so what
/// shows the poster draws the new one rather than asking the server whether
/// the old one is still up.
class SaveSetPoster({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase db,
  required final SetPosters posters,
}) extends Behaviour<SaveSetPosterParams, ScoreSet> {
  @override
  String get description => 'putting up the poster of a set';

  @override
  Future<ScoreSet> action(
    SaveSetPosterParams input,
    BehaviourTrack? track,
  ) async {
    track?.addAttribute('set', input.setId);
    final mediaType =
        posterMediaTypeOf(input.picture) ??
        (throw const FormatException(
          'This file is not a JPEG, PNG or WebP picture.',
        ));

    final etag = await api.putPoster(input.setId, mediaType, input.picture);
    final before = await db.get(input.setId);
    await posters.write((
      setId: input.setId,
      etag: etag,
      setLastChangedAt: before?.lastChangedAt ?? beginningOfTime,
    ), input.picture);

    final set =
        await api.getSet(input.setId) ??
        (throw Exception('failed to read back the set which was just changed'));
    await posters.confirm(input.setId, set.lastChangedAt);
    await db.put(set);
    return set;
  }
}
