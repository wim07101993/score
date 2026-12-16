import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';

class const SaveCollectionCoverParams({
  required final String collectionId,
  required final Uint8List image,
});

/// Gives a collection cover art, or replaces the cover it has.
///
/// The image is kept on this device as soon as the server has taken it, under
/// the tag the server answered with, so that the device that uploaded a cover
/// never downloads it.
///
/// A new cover changes the collection, so the collection is read back
/// afterwards: the copy is kept as the one for the collection as it is now,
/// which a sync then has no reason to ask about, and the collection is stored
/// as it is now, which is what has what shows the cover redraw — a replaced
/// cover leaves `hasCover` as it was, and only the time it changed says that
/// the picture did. The copy is written before the collection is, so that
/// whatever redraws finds the new picture there.
class SaveCollectionCover({
  super.monitor,
  required final CollectionsApi api,
  required final CollectionsDatabase db,
  required final CollectionCovers covers,
}) extends Behaviour<SaveCollectionCoverParams, Collection> {
  @override
  String get description => 'saving the cover of a collection';

  @override
  Future<Collection> action(
    SaveCollectionCoverParams input,
    BehaviourTrack? track,
  ) async {
    final collectionId = input.collectionId;
    track?.addAttribute('collection', collectionId);
    final image = input.image;
    final mediaType =
        CollectionCover.mediaTypeOf(image) ??
        (throw const CoverIsNotAnImageException());
    if (image.length > CollectionCover.maxBytes) {
      throw const CoverIsTooLargeException();
    }

    final etag = await api.putCover(collectionId, mediaType, image);

    final collection =
        await api.getCollection(collectionId) ??
        (throw Exception(
          'failed to read back the collection whose cover was just saved',
        ));
    await covers.write(
      collectionId,
      CollectionCover(
        image: image,
        etag: etag,
        collectionLastChangedAt: collection.lastChangedAt,
      ),
    );
    await db.put(collection);
    return collection;
  }
}
