import 'dart:typed_data';

import 'package:score/features/sets/storage/set_posters_io.dart'
    if (dart.library.js_interop) 'package:score/features/sets/storage/set_posters_web.dart';

/// The pictures of the posters of the sets on this device.
///
/// They are kept as files of their own rather than in the database with the
/// sets: the database is read into memory whole, and a picture is a thousand
/// times the size of everything else about a set.
///
/// A set has one picture at most, kept with the entity tag the server gave it
/// and the `last_changed_at` of the set it was last known to be the poster of.
/// That is everything a sync needs to know whether to ask again — only once the
/// set changed — and what to ask with: the tag, in `If-None-Match`. Both are in
/// the name of the file, so a picture and what is known about it are written,
/// and replaced, in one go.
abstract interface class SetPosters() {
  static Future<SetPosters> open({required Uri server}) =>
      openSetPosters(server: server);

  /// The picture kept for [setId], or `null` when there is none.
  Future<Uint8List?> read(String setId);

  /// Keeps [picture] as the poster of [poster]'s set, in place of whatever was
  /// kept for it before: a set has one poster.
  Future<void> write(KeptPoster poster, Uint8List picture);

  /// Records that the picture kept for [setId] is still the poster of the set
  /// as it was at [setLastChangedAt], which is what the server answered when
  /// asked with its tag. The picture itself is not written again. Nothing
  /// happens when there is no picture kept for the set.
  Future<void> confirm(String setId, DateTime setLastChangedAt);

  /// Forgets the picture kept for [setId].
  Future<void> remove(String setId);

  /// What is known about every picture kept.
  Future<List<KeptPoster>> kept();

  /// Forgets every picture, which is what happens to the sets themselves when
  /// somebody else signs in on this device.
  Future<void> clear();
}

/// What is known about a picture kept for a set: the entity tag the server
/// gave it, and the `last_changed_at` of the set it was last known to be the
/// poster of.
typedef KeptPoster = ({String setId, String etag, DateTime setLastChangedAt});

const _posterExtension = '.poster';

/// The name a picture is kept under: the set, the moment the set was at, then
/// the tag, separated by dots. The set and the tag are encoded, dots included,
/// so the only dots left in the name are the ones between them: an entity tag
/// is whatever the server says it is, and nothing is assumed of it.
String setPosterName(KeptPoster poster) {
  String encode(String part) =>
      Uri.encodeComponent(part).replaceAll('.', '%2E');
  return '${encode(poster.setId)}'
      '.${poster.setLastChangedAt.microsecondsSinceEpoch}'
      '.${encode(poster.etag)}'
      '$_posterExtension';
}

/// What [setPosterName] put in [name], or `null` for a name it did not make.
KeptPoster? keptPosterOfName(String name) {
  if (!name.endsWith(_posterExtension)) return null;
  final parts = name
      .substring(0, name.length - _posterExtension.length)
      .split('.');
  if (parts.length != 3) return null;
  final micros = int.tryParse(parts[1]);
  if (parts[0].isEmpty || micros == null) return null;
  // Decoding fails on anything but whole escapes, which setPosterName never
  // leaves out; a name with others in it is somebody else's file.
  final escaped = RegExp(r'^(?:[^%]|%[0-9A-Fa-f]{2})+$');
  if (!escaped.hasMatch(parts[0]) || !escaped.hasMatch(parts[2])) return null;
  try {
    return (
      setId: Uri.decodeComponent(parts[0]),
      etag: Uri.decodeComponent(parts[2]),
      setLastChangedAt: DateTime.fromMicrosecondsSinceEpoch(
        micros,
        isUtc: true,
      ),
    );
  } on FormatException {
    // Escapes that are not UTF-8.
    return null;
  }
}

class InMemorySetPosters() implements SetPosters {
  final Map<String, ({KeptPoster poster, Uint8List picture})> _posters = {};

  @override
  Future<Uint8List?> read(String setId) async => _posters[setId]?.picture;

  @override
  Future<void> write(KeptPoster poster, Uint8List picture) async =>
      _posters[poster.setId] = (poster: poster, picture: picture);

  @override
  Future<void> confirm(String setId, DateTime setLastChangedAt) async {
    final kept = _posters[setId];
    if (kept == null) return;
    _posters[setId] = (
      poster: (
        setId: setId,
        etag: kept.poster.etag,
        setLastChangedAt: setLastChangedAt,
      ),
      picture: kept.picture,
    );
  }

  @override
  Future<void> remove(String setId) async => _posters.remove(setId);

  @override
  Future<List<KeptPoster>> kept() async =>
      _posters.values.map((kept) => kept.poster).toList(growable: false);

  @override
  Future<void> clear() async => _posters.clear();
}
