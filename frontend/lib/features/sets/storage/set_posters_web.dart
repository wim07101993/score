import 'dart:js_interop';
import 'dart:typed_data';

import 'package:score/features/sets/storage/set_posters.dart';
import 'package:web/web.dart' as web;

/// The pictures are kept in the origin's private file system, next to the
/// scores' documents and for the same reason: IndexedDB, where the sets are,
/// is read into memory whole. A browser without one keeps them in memory, for
/// as long as the page is open.
Future<SetPosters> openSetPosters() async {
  try {
    final root = await web.window.navigator.storage.getDirectory().toDart;
    final directory = await root
        .getDirectoryHandle(
          'set_posters',
          web.FileSystemGetDirectoryOptions(create: true),
        )
        .toDart;
    return OriginSetPosters(directory: directory);
  } catch (_) {
    return InMemorySetPosters();
  }
}

class OriginSetPosters({
  required final web.FileSystemDirectoryHandle directory,
}) implements SetPosters {
  @override
  Future<Uint8List?> read(String setId, String digest) async {
    final web.FileSystemFileHandle handle;
    try {
      handle = await directory
          .getFileHandle(setPosterName(setId, digest))
          .toDart;
    } catch (_) {
      return null;
    }
    final file = await handle.getFile().toDart;
    final picture = (await file.arrayBuffer().toDart).toDart.asUint8List();
    return picture.isEmpty ? null : picture;
  }

  @override
  Future<void> write(String setId, String digest, Uint8List picture) async {
    final name = setPosterName(setId, digest);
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
        await writable.write(picture.toJS).toDart;
      } finally {
        await writable.close().toDart;
      }
      await writing._moveTo(directory, name.toJS).toDart;
    } catch (_) {
      await _removeIfThere(writingName);
      rethrow;
    }
    for (final other in await kept()) {
      if (other.setId == setId && other.digest != digest) {
        await _removeIfThere(setPosterName(other.setId, other.digest));
      }
    }
  }

  Future<void> _removeIfThere(String name) async {
    try {
      await directory.removeEntry(name).toDart;
    } catch (_) {}
  }

  @override
  Future<void> remove(String setId) async {
    for (final other in await kept()) {
      if (other.setId == setId) {
        await _removeIfThere(setPosterName(other.setId, other.digest));
      }
    }
  }

  @override
  Future<List<KeptPoster>> kept() async {
    final kept = <KeptPoster>[];
    final names = directory._keys();
    while (true) {
      final next = await names.next().toDart;
      if (next.done) break;
      final poster = keptPosterOfName(next.value!.toDart);
      if (poster != null) kept.add(poster);
    }
    return kept;
  }

  @override
  Future<void> clear() async {
    for (final poster in await kept()) {
      await _removeIfThere(setPosterName(poster.setId, poster.digest));
    }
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
