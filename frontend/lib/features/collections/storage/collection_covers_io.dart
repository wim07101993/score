import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/storage/server_directory.dart';

Future<CollectionCovers> openCollectionCovers({required Uri server}) async {
  final directory = Directory(
    p.join((await serverDirectory(server)).path, 'collection_covers'),
  );
  await directory.create(recursive: true);
  return FileCollectionCovers(directory: directory);
}

class FileCollectionCovers({
  required final Directory directory,
}) implements CollectionCovers {
  File _file(String collectionId) {
    return File(p.join(directory.path, coverFileName(collectionId)));
  }

  @override
  Future<CollectionCover?> read(String collectionId) async {
    final file = _file(collectionId);
    return await file.exists()
        ? CollectionCover.fromBytes(await file.readAsBytes())
        : null;
  }

  @override
  Future<void> write(String collectionId, CollectionCover cover) async {
    final file = _file(collectionId);
    final writing = File('${file.path}.writing');
    await writing.writeAsBytes(cover.toBytes(), flush: true);
    await writing.rename(file.path);
  }

  @override
  Future<void> remove(String collectionId) async {
    final file = _file(collectionId);
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<List<String>> collectionIds() async {
    final collectionIds = <String>[];
    await for (final entry in directory.list()) {
      if (entry is! File) continue;
      final collectionId = collectionIdOfCoverFile(p.basename(entry.path));
      if (collectionId != null) collectionIds.add(collectionId);
    }
    return collectionIds;
  }
}
