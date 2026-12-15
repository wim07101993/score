import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';

/// Takes the cover art off a collection. The image itself is left on the
/// device until the next sync of the covers lets it go, since another
/// collection may have the same one.
class DeleteCollectionCover({
  super.monitor,
  required final CollectionsApi api,
  required final CollectionsDatabase db,
}) extends Behaviour<String, Collection> {
  @override
  String get description => 'taking the cover off a collection';

  @override
  Future<Collection> action(String collectionId, BehaviourTrack? track) async {
    track?.addAttribute('collection', collectionId);
    final saved = await api.deleteCover(collectionId);
    await db.put(saved);
    return saved;
  }
}
