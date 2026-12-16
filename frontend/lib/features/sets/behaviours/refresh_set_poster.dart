import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';

/// Brings the picture kept for the poster of a set in line with the set.
///
/// A set says only whether it has a poster, so the picture kept is trusted for
/// as long as the set it was kept for has not changed. Once it has — a poster
/// put up, replaced or taken down is a change to the set, and so is anything
/// else about it — the server is asked again, with the tag of the picture
/// kept: a picture that is still the poster is answered with nothing but
/// `304 Not Modified`, and only a new one is sent.
///
/// Without a network the picture kept, if any, is left as it is, for the next
/// time to ask.
class RefreshSetPoster({
  super.monitor,
  required final SetPosters posters,
  required final SetsApi api,
}) extends Behaviour<ScoreSet, void> {
  @override
  String get description => 'bringing the poster of a set up to date';

  @override
  Future<void> action(ScoreSet set, BehaviourTrack? track) async {
    track?.addAttribute('set', set.id);
    if (!set.hasPoster) {
      await posters.remove(set.id);
      return;
    }

    final kept = (await posters.kept())
        .where((poster) => poster.setId == set.id)
        .firstOrNull;
    if (kept != null &&
        kept.setLastChangedAt.isAtSameMomentAs(set.lastChangedAt)) {
      return;
    }
    if (!await api.canBeReached()) {
      return;
    }

    final fetched = await api.getPoster(set.id, ifNoneMatch: kept?.etag);
    switch (fetched) {
      case PosterPicture(:final etag, :final picture):
        await posters.write((
          setId: set.id,
          etag: etag,
          setLastChangedAt: set.lastChangedAt,
        ), picture);
      case PosterNotModified():
        await posters.confirm(set.id, set.lastChangedAt);
      case null:
        // Taken down since this device last synced the set; the set that says
        // so is on its way.
        await posters.remove(set.id);
    }
  }
}
