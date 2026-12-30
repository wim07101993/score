import 'dart:convert';
import 'dart:typed_data';

import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/storage/kept_sounds_io.dart'
    if (dart.library.js_interop) 'package:score/features/playback/storage/kept_sounds_web.dart';

/// The instruments on this device, one file each.
///
/// What a file is called says which recordings are in it, so the folder is all
/// there is to know about what is here.
abstract interface class KeptSounds() {
  static Future<KeptSounds> open() => openKeptSounds();

  Future<List<KeptSound>> list();

  Future<Uint8List> read(KeptSound sound);

  /// The bytes from [start] up to [end], for what a file says about itself.
  Future<Uint8List> readPart(KeptSound sound, int start, int end);

  /// Keeps an instrument, in the place of other recordings of it.
  ///
  /// Throws a [NoRoomForSoundsException] when it does not fit.
  Future<void> write(Sound sound, Uint8List content);

  Future<void> remove(KeptSound sound);
}

class const NoRoomForSoundsException() implements Exception {
  @override
  String toString() => 'There is not enough room on this device.';
}

const _extension = '.sound';

String keptSoundFileName(String name, String digest) =>
    '$name-$digest$_extension';

KeptSound? keptSoundOfFile(String fileName, int size) {
  if (!fileName.endsWith(_extension)) {
    return null;
  }
  final parts = fileName
      .substring(0, fileName.length - _extension.length)
      .split('-');
  return parts.length == 2
      ? KeptSound(name: parts.first, digest: parts.last, size: size)
      : null;
}

extension KeptSoundCredits on KeptSounds {
  /// Whose recordings are in [sound]: a file starts with `SNDS`, how long what
  /// it says about itself is, and that.
  Future<List<SoundCredit>> creditsOf(KeptSound sound) async {
    const headerAt = 8;
    final start = await readPart(sound, 0, headerAt);
    final length = ByteData.sublistView(start).getUint32(4, Endian.little);
    final header = await readPart(sound, headerAt, headerAt + length);
    final json = jsonDecode(utf8.decode(header)) as Map<String, Object?>;
    return [
      for (final credit in json['credits']! as List)
        SoundCredit.fromJson(credit as Map<String, Object?>),
    ];
  }
}

class InMemoryKeptSounds() implements KeptSounds {
  final Map<String, Uint8List> _files = {};

  @override
  Future<List<KeptSound>> list() async => [
    for (final MapEntry(:key, :value) in _files.entries)
      ?keptSoundOfFile(key, value.length),
  ];

  @override
  Future<Uint8List> read(KeptSound sound) async =>
      _files[keptSoundFileName(sound.name, sound.digest)]!;

  @override
  Future<Uint8List> readPart(KeptSound sound, int start, int end) async =>
      Uint8List.sublistView(await read(sound), start, end);

  @override
  Future<void> write(Sound sound, Uint8List content) async {
    final earlier = await list();
    _files[keptSoundFileName(sound.name, sound.digest)] = content;
    for (final other in earlier) {
      if (other.name == sound.name && other.digest != sound.digest) {
        await remove(other);
      }
    }
  }

  @override
  Future<void> remove(KeptSound sound) async =>
      _files.remove(keptSoundFileName(sound.name, sound.digest));
}
