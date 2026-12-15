import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:crypto/crypto.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/storage/collections_api.dart';

/// The cover art of a collection, from this device when it is here and from
/// the server when it is not, kept for next time. Nothing for a collection
/// without a cover, or one whose cover is not here and cannot be fetched now.
///
/// What is fetched is kept under the digest of what came, not under the one
/// the collection says: should the cover have been replaced in between, the
/// image is still kept under the name of what it is, and the collection
/// catches up at its next sync.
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
    final cover = collection.cover;
    if (cover == null) {
      return null;
    }
    track?.addAttribute('collection', collection.id);

    final kept = await covers.read(cover.digest);
    if (kept != null) {
      return kept;
    }
    if (!await api.canBeReached()) {
      return null;
    }

    final image = await api.getCover(collection.id);
    if (image == null) {
      return null;
    }
    await covers.write(sha256.convert(image).toString(), image);
    return image;
  }
}
