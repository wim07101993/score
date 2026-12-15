import 'dart:typed_data';

import 'package:score/features/collections/storage/collection_covers_io.dart'
    if (dart.library.js_interop) 'package:score/features/collections/storage/collection_covers_web.dart';

/// The cover art of the collections on this device, kept as files the way a
/// score's MusicXML is: a collection is in the database, and the image is too
/// large to keep in there with it.
///
/// An image is kept under its digest rather than under the collection it is
/// the cover of. The digest is what a collection says its cover is, so having
/// the file is having the cover, a cover that was replaced is simply a digest
/// nothing points at any more, and two collections with the same cover share
/// one file.
abstract interface class CollectionCovers() {
  static Future<CollectionCovers> open() => openCollectionCovers();

  Future<Uint8List?> read(String digest);

  Future<void> write(String digest, List<int> image);

  Future<void> remove(String digest);

  Future<List<String>> digests();
}

const _coverExtension = '.cover';

String coverFileName(String digest) =>
    '${Uri.encodeComponent(digest)}$_coverExtension';

String? digestOfCoverFile(String name) => name.endsWith(_coverExtension)
    ? Uri.decodeComponent(
        name.substring(0, name.length - _coverExtension.length),
      )
    : null;

class InMemoryCollectionCovers() implements CollectionCovers {
  final Map<String, Uint8List> _covers = {};

  @override
  Future<Uint8List?> read(String digest) async => _covers[digest];

  @override
  Future<void> write(String digest, List<int> image) async =>
      _covers[digest] = Uint8List.fromList(image);

  @override
  Future<void> remove(String digest) async => _covers.remove(digest);

  @override
  Future<List<String>> digests() async => _covers.keys.toList(growable: false);
}
