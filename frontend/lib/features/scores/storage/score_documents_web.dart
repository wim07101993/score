import 'dart:js_interop';

import 'package:score/features/scores/storage/score_documents.dart';
import 'package:web/web.dart' as web;

Future<ScoreDocuments> openScoreDocuments() async {
  final storage = web.window.navigator.storage;
  try {
    await storage.persist().toDart;
  } catch (_) {}
  final root = await storage.getDirectory().toDart;
  final directory = await root
      .getDirectoryHandle(
        'scores',
        web.FileSystemGetDirectoryOptions(create: true),
      )
      .toDart;
  return OriginScoreDocuments(directory: directory);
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
    return (await file.text().toDart).toDart;
  }

  @override
  Future<void> write(String scoreId, String musicXml) async {
    final handle = await directory
        .getFileHandle(
          scoreDocumentName(scoreId),
          web.FileSystemGetFileOptions(create: true),
        )
        .toDart;
    final writable = await handle
        .createWritable(
          web.FileSystemCreateWritableOptions(keepExistingData: false),
        )
        .toDart;
    try {
      await writable.write(musicXml.toJS).toDart;
    } finally {
      await writable.close().toDart;
    }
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
