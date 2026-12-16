import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';

/// Brings the covers on this device in line with the collections on it.
///
/// It runs after the collections are synced, so that a collection read at a
/// gig without a network shows the cover it had at home. A collection says
/// whether it has a cover and nothing more, but changing its cover changes the
/// collection: so a cover kept for a collection that has not changed since is
/// left alone without asking, and one kept for a collection that has is asked
/// about with the tag it was served under — a title that was corrected costs a
/// `304`, and only a cover that was replaced is downloaded again. A collection
/// with a cover that is not here yet has it fetched; one without a cover, or
/// one that is gone, has its copy let go of.
class SyncCollectionCovers({
  super.monitor,
  required final CollectionsDatabase db,
  required final CollectionCovers covers,
  required final CollectionsApi api,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'syncing the covers of the collections';

  @override
  Future<void> action(BehaviourTrack? track) async {
    final collections = await db.getAll();
    final withCover = {
      for (final collection in collections)
        if (collection.hasCover) collection.id,
    };

    for (final collectionId in await covers.collectionIds()) {
      if (!withCover.contains(collectionId)) {
        await covers.remove(collectionId);
      }
    }

    for (final collection in collections) {
      if (!collection.hasCover) {
        continue;
      }
      final kept = await covers.read(collection.id);
      if (kept != null && kept.isCurrentFor(collection.lastChangedAt)) {
        continue;
      }
      final cover = await api.getCover(collection, kept: kept);
      if (cover == null) {
        await covers.remove(collection.id);
      } else {
        await covers.write(collection.id, cover);
      }
    }
  }
}
