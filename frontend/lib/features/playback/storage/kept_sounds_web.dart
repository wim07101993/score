import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:web/web.dart' as web;

Future<KeptSounds> openKeptSounds() async {
  try {
    final root = await web.window.navigator.storage.getDirectory().toDart;
    final directory = await root
        .getDirectoryHandle(
          'sounds',
          web.FileSystemGetDirectoryOptions(create: true),
        )
        .toDart;
    // Safari before 26 has the files, but no way to write them from here.
    final fileHandle = globalContext['FileSystemFileHandle']! as JSObject;
    if (!(fileHandle['prototype']! as JSObject).has('createWritable')) {
      return InMemoryKeptSounds();
    }
    return OriginKeptSounds(directory: directory);
  } catch (_) {
    return InMemoryKeptSounds();
  }
}

class OriginKeptSounds({
  required final web.FileSystemDirectoryHandle directory,
}) implements KeptSounds {
  Future<web.File> _file(String fileName) async {
    final handle = await directory.getFileHandle(fileName).toDart;
    return await handle.getFile().toDart;
  }

  @override
  Future<List<KeptSound>> list() async {
    final sounds = <KeptSound>[];
    final names = directory._keys();
    while (true) {
      final next = await names.next().toDart;
      if (next.done) break;
      final fileName = next.value!.toDart;
      if (keptSoundOfFile(fileName, 0) == null) continue;
      try {
        final size = (await _file(fileName)).size;
        sounds.add(keptSoundOfFile(fileName, size)!);
      } catch (error) {
        // Newer recordings took its place while the others were looked at.
        if (!error.toString().contains('NotFoundError')) rethrow;
      }
    }
    return sounds;
  }

  @override
  Future<Uint8List> read(KeptSound sound) async {
    final file = await _file(keptSoundFileName(sound.name, sound.digest));
    return await _bytesOf(file);
  }

  @override
  Future<Uint8List> readPart(KeptSound sound, int start, int end) async {
    final file = await _file(keptSoundFileName(sound.name, sound.digest));
    return await _bytesOf(file.slice(start, end));
  }

  Future<Uint8List> _bytesOf(web.Blob blob) async =>
      (await blob.arrayBuffer().toDart).toDart.asUint8List();

  @override
  Future<void> write(Sound sound, Uint8List content) async {
    final earlier = await list();
    final name = keptSoundFileName(sound.name, sound.digest);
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
      // Not closed when writing fails: that fails too, and would hide why.
      await writable.write(content.toJS).toDart;
      await writable.close().toDart;
      await writing._moveTo(directory, name.toJS).toDart;
    } catch (error) {
      await _removeIfThere(writingName);
      if (error.toString().contains('QuotaExceededError')) {
        throw const NoRoomForSoundsException();
      }
      rethrow;
    }
    for (final other in earlier) {
      if (other.name == sound.name && other.digest != sound.digest) {
        await remove(other);
      }
    }
  }

  @override
  Future<void> remove(KeptSound sound) =>
      _removeIfThere(keptSoundFileName(sound.name, sound.digest));

  Future<void> _removeIfThere(String fileName) async {
    try {
      await directory.removeEntry(fileName).toDart;
    } catch (_) {}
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
