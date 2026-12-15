import 'package:behaviour/behaviour.dart';
import 'package:crypto/crypto.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';

/// Brings the covers on this device in line with the collections on it: the
/// cover of every collection is fetched when its digest is not here yet, and an
/// image no collection points at any more is let go.
///
/// It runs after the collections are synced, so that a collection read at a
/// gig without a network shows the cover it had at home. A cover whose digest
/// is already here is not asked for again, which is what keeps a sync from
/// downloading every cover every time — the collection says which image it is,
/// and the image never changes under the same digest.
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
    final wanted = {
      for (final collection in collections)
        if (collection.cover case final cover?) cover.digest,
    };
    final kept = (await covers.digests()).toSet();

    for (final digest in kept.difference(wanted)) {
      await covers.remove(digest);
    }

    for (final collection in collections) {
      final cover = collection.cover;
      if (cover == null || kept.contains(cover.digest)) {
        continue;
      }
      final image = await api.getCover(collection.id);
      if (image == null) {
        continue;
      }
      await covers.write(sha256.convert(image).toString(), image);
    }
  }
}
