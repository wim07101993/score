import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:score/features/collections/storage/collection_covers.dart';

Future<CollectionCovers> openCollectionCovers() async {
  final directory = Directory(
    p.join((await getApplicationSupportDirectory()).path, 'collection_covers'),
  );
  await directory.create(recursive: true);
  return FileCollectionCovers(directory: directory);
}

class FileCollectionCovers({
  required final Directory directory,
}) implements CollectionCovers {
  File _file(String digest) {
    return File(p.join(directory.path, coverFileName(digest)));
  }

  @override
  Future<Uint8List?> read(String digest) async {
    final file = _file(digest);
    return await file.exists() ? await file.readAsBytes() : null;
  }

  @override
  Future<void> write(String digest, List<int> image) async {
    final file = _file(digest);
    final writing = File('${file.path}.writing');
    await writing.writeAsBytes(image, flush: true);
    await writing.rename(file.path);
  }

  @override
  Future<void> remove(String digest) async {
    final file = _file(digest);
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<List<String>> digests() async {
    final digests = <String>[];
    await for (final entry in directory.list()) {
      if (entry is! File) continue;
      final digest = digestOfCoverFile(p.basename(entry.path));
      if (digest != null) digests.add(digest);
    }
    return digests;
  }
}
