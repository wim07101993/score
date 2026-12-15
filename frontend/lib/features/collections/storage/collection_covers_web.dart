import 'dart:js_interop';
import 'dart:typed_data';

import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:web/web.dart' as web;

Future<CollectionCovers> openCollectionCovers() async {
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
  Future<web.FileSystemFileHandle?> _handle(String digest) async {
    try {
      return await directory.getFileHandle(coverFileName(digest)).toDart;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Uint8List?> read(String digest) async {
    final handle = await _handle(digest);
    if (handle == null) {
      return null;
    }
    final file = await handle.getFile().toDart;
    final bytes = (await file.arrayBuffer().toDart).toDart.asUint8List();
    return bytes.isEmpty ? null : bytes;
  }

  @override
  Future<void> write(String digest, List<int> image) async {
    final name = coverFileName(digest);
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
        await writable.write(Uint8List.fromList(image).toJS).toDart;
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
  Future<void> remove(String digest) async {
    if (await _handle(digest) == null) {
      return;
    }
    await directory.removeEntry(coverFileName(digest)).toDart;
  }

  @override
  Future<List<String>> digests() async {
    final digests = <String>[];
    final names = directory._keys();
    while (true) {
      final next = await names.next().toDart;
      if (next.done) break;
      final digest = digestOfCoverFile(next.value!.toDart);
      if (digest != null) digests.add(digest);
    }
    return digests;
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
