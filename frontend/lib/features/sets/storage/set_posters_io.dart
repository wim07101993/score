import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/storage/server_directory.dart';

Future<SetPosters> openSetPosters({required Uri server}) async {
  final directory = Directory(
    p.join((await serverDirectory(server)).path, 'set_posters'),
  );
  await directory.create(recursive: true);
  return FileSetPosters(directory: directory);
}

class FileSetPosters({
  required final Directory directory,
}) implements SetPosters {
  File _file(KeptPoster poster) {
    return File(p.join(directory.path, setPosterName(poster)));
  }

  @override
  Future<Uint8List?> read(String setId) async {
    for (final poster in await kept()) {
      if (poster.setId != setId) continue;
      try {
        return await _file(poster).readAsBytes();
      } on PathNotFoundException {
        // Replaced between listing it and reading it.
      }
    }
    return null;
  }

  @override
  Future<void> write(KeptPoster poster, Uint8List picture) async {
    final file = _file(poster);
    final writing = File('${file.path}.writing');
    await writing.writeAsBytes(picture, flush: true);
    await writing.rename(file.path);
    for (final other in await kept()) {
      if (other.setId == poster.setId &&
          setPosterName(other) != setPosterName(poster)) {
        await _delete(_file(other));
      }
    }
  }

  @override
  Future<void> confirm(String setId, DateTime setLastChangedAt) async {
    for (final poster in await kept()) {
      if (poster.setId != setId) continue;
      final confirmed = (
        setId: setId,
        etag: poster.etag,
        setLastChangedAt: setLastChangedAt,
      );
      if (setPosterName(confirmed) == setPosterName(poster)) continue;
      await _file(poster).rename(_file(confirmed).path);
    }
  }

  @override
  Future<void> remove(String setId) async {
    for (final poster in await kept()) {
      if (poster.setId == setId) {
        await _delete(_file(poster));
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
      await _delete(_file(poster));
    }
  }

  Future<void> _delete(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }
}
