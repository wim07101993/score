import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/storage/collections_api.dart';

/// The cover art of a collection, from this device when it is here and from
/// the server when it is not, kept for next time. Nothing for a collection
/// without a cover, or one whose cover is not here and cannot be fetched now.
///
/// A copy kept for the collection as it was before it last changed may be of
/// a cover that has been replaced since, so it is asked about when the server
/// can be reached — which costs a `304` when it has not — and shown as it is
/// when it cannot: an old cover at a gig without a network is better than none.
class GetCollectionCover({
  super.monitor,
  required final CollectionCovers covers,
  required final CollectionsApi api,
}) extends Behaviour<Collection, Uint8List?> {
  @override
  String get description => 'reading the cover of a collection';

  @override
  Future<Uint8List?> action(
    Collection collection,
    BehaviourTrack? track,
  ) async {
    if (!collection.hasCover) {
      return null;
    }
    track?.addAttribute('collection', collection.id);

    final kept = await covers.read(collection.id);
    if (kept != null && kept.isCurrentFor(collection.lastChangedAt)) {
      return kept.image;
    }
    if (!await api.canBeReached()) {
      return kept?.image;
    }

    final cover = await api.getCover(collection, kept: kept);
    if (cover == null) {
      await covers.remove(collection.id);
      return null;
    }
    await covers.write(collection.id, cover);
    return cover.image;
  }
}
