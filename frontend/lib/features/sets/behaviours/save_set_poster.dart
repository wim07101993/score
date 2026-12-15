import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/behaviours/get_set.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';

class const SaveSetPosterParams({
  required final String setId,
  required final Uint8List picture,
});

/// Puts a picture up as the poster of a set: on the server first, and on this
/// device once the server has taken it, the way everything about a set is
/// written.
///
/// The picture is kept here as it was picked, under the digest the server
/// answered with, so the sync that brings the set back with that digest finds
/// it already here and fetches nothing.
class SaveSetPoster({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase db,
  required final SetPosters posters,
  required final FetchSet fetch,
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

    final poster = await api.putPoster(input.setId, mediaType, input.picture);
    await posters.write(input.setId, poster.digest, input.picture);

    final updated = await db.updateExisting(
      input.setId,
      (current) => current.withPoster(poster),
    );
    return updated ??
        await fetch.action(input.setId, track) ??
        (throw Exception('failed to read back the set which was just changed'));
  }
}
