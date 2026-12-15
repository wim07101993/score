import 'dart:typed_data';

import 'package:score/features/sets/storage/set_posters_io.dart'
    if (dart.library.js_interop) 'package:score/features/sets/storage/set_posters_web.dart';

/// The pictures of the posters of the sets on this device.
///
/// They are kept as files of their own rather than in the database with the
/// sets: the database is read into memory whole, and a picture is a thousand
/// times the size of everything else about a set. A picture is kept under the
/// set and the digest the server gave it, so whether the one a set names is
/// here is a question of whether there is a file by that name, and a poster that
/// was replaced is never mistaken for the one that replaced it.
abstract interface class SetPosters() {
  static Future<SetPosters> open() => openSetPosters();

  /// The picture of the poster of [setId] with [digest], or `null` when it is
  /// not on this device.
  Future<Uint8List?> read(String setId, String digest);

  /// Keeps [picture] as the poster of [setId] with [digest], and forgets any
  /// other picture kept for that set: a set has one poster.
  Future<void> write(String setId, String digest, Uint8List picture);

  /// Forgets every picture kept for [setId].
  Future<void> remove(String setId);

  /// Every picture kept, by the set and the digest it was kept under.
  Future<List<KeptPoster>> kept();

  /// Forgets every picture, which is what happens to the sets themselves when
  /// somebody else signs in on this device.
  Future<void> clear();
}

typedef KeptPoster = ({String setId, String digest});

const _posterExtension = '.poster';

/// The name a picture is kept under: the set, then the digest. A digest is hex
/// and a set id is a uuid, so the dot between them is never part of either;
/// the id is encoded all the same, as a score's document name is.
String setPosterName(String setId, String digest) =>
    '${Uri.encodeComponent(setId)}.$digest$_posterExtension';

KeptPoster? keptPosterOfName(String name) {
  if (!name.endsWith(_posterExtension)) return null;
  final stem = name.substring(0, name.length - _posterExtension.length);
  final dot = stem.lastIndexOf('.');
  if (dot <= 0) return null;
  return (
    setId: Uri.decodeComponent(stem.substring(0, dot)),
    digest: stem.substring(dot + 1),
  );
}

class InMemorySetPosters() implements SetPosters {
  final Map<String, ({String digest, Uint8List picture})> _posters = {};

  @override
  Future<Uint8List?> read(String setId, String digest) async {
    final kept = _posters[setId];
    return kept != null && kept.digest == digest ? kept.picture : null;
  }

  @override
  Future<void> write(String setId, String digest, Uint8List picture) async =>
      _posters[setId] = (digest: digest, picture: picture);

  @override
  Future<void> remove(String setId) async => _posters.remove(setId);

  @override
  Future<List<KeptPoster>> kept() async => _posters.entries
      .map((kept) => (setId: kept.key, digest: kept.value.digest))
      .toList(growable: false);

  @override
  Future<void> clear() async => _posters.clear();
}
