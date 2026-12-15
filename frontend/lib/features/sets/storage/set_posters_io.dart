import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:score/features/sets/storage/set_posters.dart';

Future<SetPosters> openSetPosters() async {
  final directory = Directory(
    p.join((await getApplicationSupportDirectory()).path, 'set_posters'),
  );
  await directory.create(recursive: true);
  return FileSetPosters(directory: directory);
}

class FileSetPosters({
  required final Directory directory,
}) implements SetPosters {
  File _file(String setId, String digest) {
    return File(p.join(directory.path, setPosterName(setId, digest)));
  }

  @override
  Future<Uint8List?> read(String setId, String digest) async {
    final file = _file(setId, digest);
    return await file.exists() ? await file.readAsBytes() : null;
  }

  @override
  Future<void> write(String setId, String digest, Uint8List picture) async {
    final file = _file(setId, digest);
    final writing = File('${file.path}.writing');
    await writing.writeAsBytes(picture, flush: true);
    await writing.rename(file.path);
    for (final other in await kept()) {
      if (other.setId == setId && other.digest != digest) {
        await _delete(_file(other.setId, other.digest));
      }
    }
  }

  @override
  Future<void> remove(String setId) async {
    for (final other in await kept()) {
      if (other.setId == setId) {
        await _delete(_file(other.setId, other.digest));
      }
    }
  }

  @override
  Future<List<KeptPoster>> kept() async {
    final kept = <KeptPoster>[];
    await for (final entry in directory.list()) {
      if (entry is! File) continue;
      final poster = keptPosterOfName(p.basename(entry.path));
      if (poster != null) kept.add(poster);
    }
    return kept;
  }

  @override
  Future<void> clear() async {
    for (final poster in await kept()) {
      await _delete(_file(poster.setId, poster.digest));
    }
  }

  Future<void> _delete(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }
}
