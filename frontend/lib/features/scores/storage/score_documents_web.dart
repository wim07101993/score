import 'dart:js_interop';

import 'package:score/features/scores/storage/score_documents.dart';
import 'package:web/web.dart' as web;

Future<ScoreDocuments> openScoreDocuments({
  // Not needed: each site keeps its own data, see serverDirectory.
  required Uri server,
}) async {
  try {
    final root = await web.window.navigator.storage.getDirectory().toDart;
    final directory = await root
        .getDirectoryHandle(
          'scores',
          web.FileSystemGetDirectoryOptions(create: true),
        )
        .toDart;
    return OriginScoreDocuments(directory: directory);
  } catch (_) {
    return InMemoryScoreDocuments();
  }
}

class OriginScoreDocuments({
  required final web.FileSystemDirectoryHandle directory,
}) implements ScoreDocuments {
  Future<web.FileSystemFileHandle?> _handle(String scoreId) async {
    try {
      return await directory.getFileHandle(scoreDocumentName(scoreId)).toDart;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> read(String scoreId) async {
    final handle = await _handle(scoreId);
    if (handle == null) {
      return null;
    }
    final file = await handle.getFile().toDart;
    final text = (await file.text().toDart).toDart;
    return text.isEmpty ? null : text;
  }

  @override
  Future<void> write(String scoreId, String musicXml) async {
    final name = scoreDocumentName(scoreId);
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
        await writable.write(musicXml.toJS).toDart;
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
  Future<void> remove(String scoreId) async {
    if (await _handle(scoreId) == null) {
      return;
    }
    await directory.removeEntry(scoreDocumentName(scoreId)).toDart;
  }

  @override
  Future<List<String>> ids() async {
    final ids = <String>[];
    final names = directory._keys();
    while (true) {
      final next = await names.next().toDart;
      if (next.done) break;
      final id = scoreIdOfDocument(next.value!.toDart);
      if (id != null) ids.add(id);
    }
    return ids;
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
