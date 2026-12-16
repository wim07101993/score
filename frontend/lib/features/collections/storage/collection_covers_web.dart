import 'dart:js_interop';

import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:web/web.dart' as web;

Future<CollectionCovers> openCollectionCovers({
  // Not needed: each site keeps its own data, see serverDirectory.
  required Uri server,
}) async {
  try {
    final root = await web.window.navigator.storage.getDirectory().toDart;
    final directory = await root
        .getDirectoryHandle(
          'collection_covers',
          web.FileSystemGetDirectoryOptions(create: true),
        )
        .toDart;
    return OriginCollectionCovers(directory: directory);
  } catch (_) {
    return InMemoryCollectionCovers();
  }
}

class OriginCollectionCovers({
  required final web.FileSystemDirectoryHandle directory,
}) implements CollectionCovers {
  Future<web.FileSystemFileHandle?> _handle(String collectionId) async {
    try {
      return await directory.getFileHandle(coverFileName(collectionId)).toDart;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<CollectionCover?> read(String collectionId) async {
    final handle = await _handle(collectionId);
    if (handle == null) {
      return null;
    }
    final file = await handle.getFile().toDart;
    final bytes = (await file.arrayBuffer().toDart).toDart.asUint8List();
    return CollectionCover.fromBytes(bytes);
  }

  @override
  Future<void> write(String collectionId, CollectionCover cover) async {
    final name = coverFileName(collectionId);
    final writingName = '$name.writing';
    try {
      final writing = await directory
          .getFileHandle(
            writingName,
            web.FileSystemGetFileOptions(create: true),
          )
          .toDart;
      final writable = await writing
          .createWritable(
            web.FileSystemCreateWritableOptions(keepExistingData: false),
          )
          .toDart;
      try {
        await writable.write(cover.toBytes().toJS).toDart;
      } finally {
        await writable.close().toDart;
      }
      await writing._moveTo(directory, name.toJS).toDart;
    } catch (_) {
      await _removeIfThere(writingName);
      rethrow;
    }
  }

  Future<void> _removeIfThere(String name) async {
    try {
      await directory.removeEntry(name).toDart;
    } catch (_) {}
  }

  @override
  Future<void> remove(String collectionId) async {
    if (await _handle(collectionId) == null) {
      return;
    }
    await directory.removeEntry(coverFileName(collectionId)).toDart;
  }

  @override
  Future<List<String>> collectionIds() async {
    final collectionIds = <String>[];
    final names = directory._keys();
    while (true) {
      final next = await names.next().toDart;
      if (next.done) break;
      final collectionId = collectionIdOfCoverFile(next.value!.toDart);
      if (collectionId != null) collectionIds.add(collectionId);
    }
    return collectionIds;
  }
}

extension on web.FileSystemFileHandle {
  @JS('move')
  external JSPromise<JSAny?> _moveTo(
    web.FileSystemDirectoryHandle directory,
    JSString name,
  );
}

extension on web.FileSystemDirectoryHandle {
  @JS('keys')
  external _NameIterator _keys();
}

extension type _NameIterator(JSObject _) implements JSObject {
  external JSPromise<_NextName> next();
}

extension type _NextName(JSObject _) implements JSObject {
  external bool get done;
  external JSString? get value;
}
