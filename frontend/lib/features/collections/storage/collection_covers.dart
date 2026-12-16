import 'dart:typed_data';

import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/storage/collection_covers_io.dart'
    if (dart.library.js_interop) 'package:score/features/collections/storage/collection_covers_web.dart';

/// The cover art of the collections on this device, kept as files the way a
/// score's MusicXML is: a collection is in the database, and the image is too
/// large to keep in there with it.
///
/// A cover is kept under the collection it is the cover of, one file each,
/// with the tag it was served under in the same file — see
/// [CollectionCover.toBytes]. A file that cannot be read as a cover is not
/// one: it is asked for again.
abstract interface class CollectionCovers() {
  static Future<CollectionCovers> open({required Uri server}) =>
      openCollectionCovers(server: server);

  Future<CollectionCover?> read(String collectionId);

  Future<void> write(String collectionId, CollectionCover cover);

  Future<void> remove(String collectionId);

  Future<List<String>> collectionIds();
}

const _coverExtension = '.cover';

String coverFileName(String collectionId) =>
    '${Uri.encodeComponent(collectionId)}$_coverExtension';

String? collectionIdOfCoverFile(String name) => name.endsWith(_coverExtension)
    ? Uri.decodeComponent(
        name.substring(0, name.length - _coverExtension.length),
      )
    : null;

class InMemoryCollectionCovers() implements CollectionCovers {
  final Map<String, Uint8List> _covers = {};

  @override
  Future<CollectionCover?> read(String collectionId) async =>
      switch (_covers[collectionId]) {
        final bytes? => CollectionCover.fromBytes(bytes),
        null => null,
      };

  @override
  Future<void> write(String collectionId, CollectionCover cover) async =>
      _covers[collectionId] = cover.toBytes();

  @override
  Future<void> remove(String collectionId) async =>
      _covers.remove(collectionId);

  @override
  Future<List<String>> collectionIds() async =>
      _covers.keys.toList(growable: false);
}
