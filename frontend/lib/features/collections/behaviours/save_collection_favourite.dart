import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';

class const SaveCollectionFavouriteParams({
  required final String collectionId,
  required final bool isFavourite,
});

/// Makes a collection a favourite of whoever is signed in, or no longer one. Like
/// everything else it is written to the server first, and kept on the device
/// once the server has taken it.
class SaveCollectionFavourite({
  super.monitor,
  required final CollectionsApi api,
  required final CollectionsDatabase db,
}) extends Behaviour<SaveCollectionFavouriteParams, void> {
  @override
  String get description => 'save collection favourite';

  @override
  Future<void> action(
    SaveCollectionFavouriteParams input,
    BehaviourTrack? track,
  ) async {
    track?.addAttribute('collection', input.collectionId);
    if (input.isFavourite) {
      await api.putFavourite(input.collectionId);
    } else {
      await api.deleteFavourite(input.collectionId);
    }
    await db.updateExisting(
      input.collectionId,
      (existing) => existing.copyWith(isFavourite: input.isFavourite),
    );
  }
}
