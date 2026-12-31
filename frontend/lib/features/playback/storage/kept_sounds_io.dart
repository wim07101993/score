import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';

Future<KeptSounds> openKeptSounds() async {
  final directory = Directory(
    p.join((await getApplicationSupportDirectory()).path, 'sounds'),
  );
  await directory.create(recursive: true);
  return FileKeptSounds(directory: directory);
}

class FileKeptSounds({
  required final Directory directory,
}) implements KeptSounds {
  File _file(String name, String digest) =>
      File(p.join(directory.path, keptSoundFileName(name, digest)));

  @override
  Future<List<KeptSound>> list() async {
    final sounds = <KeptSound>[];
    await for (final entry in directory.list()) {
      final fileName = p.basename(entry.path);
      if (entry is! File || keptSoundOfFile(fileName, 0) == null) continue;
      try {
        sounds.add(keptSoundOfFile(fileName, await entry.length())!);
      } on PathNotFoundException {
        // Newer recordings took its place while the others were looked at.
        continue;
      }
    }
    return sounds;
  }

  @override
  Future<Uint8List> read(KeptSound sound) =>
      _file(sound.name, sound.digest).readAsBytes();

  @override
  Future<Uint8List> readPart(KeptSound sound, int start, int end) async {
    final file = await _file(sound.name, sound.digest).open();
    try {
      await file.setPosition(start);
      return await file.read(end - start);
    } finally {
      await file.close();
    }
  }

  @override
  Future<void> write(Sound sound, Uint8List content) async {
    final writing = File(
      '${_file(sound.name, sound.digest).path}.writing',
    );
    try {
      await writing.writeAsBytes(content, flush: true);
    } on FileSystemException catch (error) {
      if (await writing.exists()) {
        await writing.delete();
      }
      throw isDiskFull(error) ? const NoRoomForSoundsException() : error;
    }
    await moveIn(sound.name, sound.digest, writing);
  }

  /// Keeps an instrument that is in [file] already.
  Future<void> moveIn(String name, String digest, File file) async {
    final earlier = await list();
    await file.rename(_file(name, digest).path);
    for (final other in earlier) {
      if (other.name == name && other.digest != digest) {
        await remove(other);
      }
    }
  }

  @override
  Future<void> remove(KeptSound sound) async {
    final file = _file(sound.name, sound.digest);
    if (await file.exists()) {
      await file.delete();
    }
  }
}

/// `ENOSPC` where there is one, and the two ways Windows says it.
bool isDiskFull(FileSystemException error) =>
    switch (error.osError?.errorCode) {
      28 => !Platform.isWindows,
      39 || 112 => Platform.isWindows,
      _ => false,
    };
