import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/behaviours/get_collection.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';

/// Takes the cover art off a collection, on the server and on this device.
class DeleteCollectionCover({
  super.monitor,
  required final CollectionsApi api,
  required final CollectionsDatabase db,
  required final CollectionCovers covers,
  required final FetchCollection fetch,
}) extends Behaviour<String, Collection> {
  @override
  String get description => 'taking the cover off a collection';

  @override
  Future<Collection> action(String collectionId, BehaviourTrack? track) async {
    track?.addAttribute('collection', collectionId);
    await api.deleteCover(collectionId);
    await covers.remove(collectionId);
    final updated = await db.updateExisting(
      collectionId,
      (current) => current.copyWith(hasCover: false),
    );
    return updated ??
        await fetch.action(collectionId, track) ??
        (throw Exception(
          'failed to read back the collection whose cover was just taken off',
        ));
  }
}
