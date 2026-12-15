import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:crypto/crypto.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';

/// The picture of the poster of a set: the one this device kept, or else the
/// one the server has, which is then kept.
///
/// A set names its poster by digest, so a picture that is kept is never asked
/// for again until the set names another. The picture fetched is kept under
/// its own digest rather than the one the set names: should the poster have
/// been replaced since this device last synced the set, the picture is the
/// new one, and the set that names it is on its way.
class GetSetPoster({
  super.monitor,
  required final SetPosters posters,
  required final SetsApi api,
}) extends Behaviour<ScoreSet, Uint8List?> {
  @override
  String get description => 'reading the poster of a set';

  @override
  Future<Uint8List?> action(ScoreSet set, BehaviourTrack? track) async {
    track?.addAttribute('set', set.id);
    final poster = set.poster;
    if (poster == null) {
      return null;
    }

    final kept = await posters.read(set.id, poster.digest);
    if (kept != null) {
      return kept;
    }

    if (!await api.canBeReached()) {
      return null;
    }
    final picture = await api.getPoster(set.id);
    if (picture == null) {
      return null;
    }
    await posters.write(set.id, sha256.convert(picture).toString(), picture);
    return picture;
  }
}
