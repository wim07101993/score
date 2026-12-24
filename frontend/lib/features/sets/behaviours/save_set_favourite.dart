import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';

class const SaveSetFavouriteParams({
  required final String setId,
  required final bool isFavourite,
});

/// Makes a set a favourite of whoever is signed in, or no longer one. Like
/// everything else it is written to the server first, and kept on the device
/// once the server has taken it.
class SaveSetFavourite({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase db,
}) extends Behaviour<SaveSetFavouriteParams, void> {
  @override
  String get description => 'save set favourite';

  @override
  Future<void> action(
    SaveSetFavouriteParams input,
    BehaviourTrack? track,
  ) async {
    track?.addAttribute('set', input.setId);
    if (input.isFavourite) {
      await api.putFavourite(input.setId);
    } else {
      await api.deleteFavourite(input.setId);
    }
    await db.updateExisting(
      input.setId,
      (existing) => existing.copyWith(isFavourite: input.isFavourite),
    );
  }
}
