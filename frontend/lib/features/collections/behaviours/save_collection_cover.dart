import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:crypto/crypto.dart';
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
/// its digest — the one the collection that comes back says its cover is — so
/// that the device that uploaded a cover never downloads it.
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
    track?.addAttribute('collection', input.collectionId);
    final image = input.image;
    final mediaType =
        CollectionCover.mediaTypeOf(image) ??
        (throw const CoverIsNotAnImageException());
    if (image.length > CollectionCover.maxBytes) {
      throw const CoverIsTooLargeException();
    }

    final saved = await api.putCover(input.collectionId, mediaType, image);
    await covers.write(sha256.convert(image).toString(), image);
    await db.put(saved);
    return saved;
  }
}
