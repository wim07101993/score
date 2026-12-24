import 'package:behaviour/behaviour.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';

class const SaveScoreFavouriteParams({
  required final String scoreId,
  required final bool isFavourite,
});

/// Makes a score a favourite of whoever is signed in, or no longer one. Like
/// everything else it is written to the server first, and kept on the device
/// once the server has taken it.
class SaveScoreFavourite({
  super.monitor,
  required final ScoresApi api,
  required final ScoresDatabase db,
}) extends Behaviour<SaveScoreFavouriteParams, void> {
  @override
  String get description => 'save score favourite';

  @override
  Future<void> action(
    SaveScoreFavouriteParams input,
    BehaviourTrack? track,
  ) async {
    track?.addAttribute('score', input.scoreId);
    if (input.isFavourite) {
      await api.putFavourite(input.scoreId);
    } else {
      await api.deleteFavourite(input.scoreId);
    }
    await db.updateExisting(
      input.scoreId,
      (existing) => existing.copyWith(isFavourite: input.isFavourite),
    );
  }
}
