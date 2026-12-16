import 'dart:convert';
import 'dart:typed_data';

import 'package:score/helpers/json_map_extensions.dart';

/// The cover art of a collection as this device keeps it: the image, the tag
/// the server served it under, and when the collection had last changed at
/// the time.
///
/// A collection says whether it has a cover and nothing more, so the tag is how
/// this device asks whether the copy it has is still the one — with an
/// `If-None-Match` that is answered `304` while it is. And since changing a
/// cover changes the collection, a copy kept for a collection that has not
/// changed since is still the one, and nobody has to ask at all.
class const CollectionCover({
  required final Uint8List image,
  required final String etag,
  required final DateTime collectionLastChangedAt,
}) {
  static const String png = 'image/png';
  static const String jpeg = 'image/jpeg';

  /// The largest cover the server keeps. Asked here as well so that a photo
  /// that is too large is said to be before it is sent, not after.
  static const int maxBytes = 8 * 1024 * 1024;

  /// What kind of image [image] is, by the bytes it starts with — which is
  /// what the server reads too — or null when it is neither of the two a cover
  /// can be.
  static String? mediaTypeOf(List<int> image) {
    bool startsWith(List<int> magic) =>
        image.length >= magic.length &&
        Iterable<int>.generate(
          magic.length,
        ).every((index) => image[index] == magic[index]);

    if (startsWith(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return png;
    }
    if (startsWith(const [0xFF, 0xD8, 0xFF])) {
      return jpeg;
    }
    return null;
  }

  /// Whether this copy was fetched for the collection as it stands. A cover
  /// that is changed changes the collection, so one that was is the one, and
  /// one that was not may still be — which is a question for the server.
  bool isCurrentFor(DateTime collectionLastChangedAt) =>
      !collectionLastChangedAt.isAfter(this.collectionLastChangedAt);

  CollectionCover copyWith({DateTime? collectionLastChangedAt}) =>
      CollectionCover(
        image: image,
        etag: etag,
        collectionLastChangedAt:
            collectionLastChangedAt ?? this.collectionLastChangedAt,
      );

  /// The cover as one file: how long what is said about it is, what is said
  /// about it, and then the image as it came. One file rather than two, so
  /// that an image and the tag it was served under are written together or
  /// not at all.
  Uint8List toBytes() {
    final about = utf8.encode(
      jsonEncode({
        'etag': etag,
        'collection_last_changed_at': collectionLastChangedAt
            .toUtc()
            .toIso8601String(),
      }),
    );
    return (BytesBuilder(copy: false)
          ..add((ByteData(4)..setUint32(0, about.length)).buffer.asUint8List())
          ..add(about)
          ..add(image))
        .takeBytes();
  }

  /// A cover as [toBytes] wrote it, or nothing for a file that is not one.
  static CollectionCover? fromBytes(Uint8List bytes) {
    try {
      final length = ByteData.sublistView(bytes, 0, 4).getUint32(0);
      final about = jsonDecode(utf8.decode(bytes.sublist(4, 4 + length)));
      if (about is! Map) return null;
      final etag = about.get<String>('etag');
      final changedAt = about.get(
        'collection_last_changed_at',
        parser: DateTime.tryParse,
      );
      if (etag == null || changedAt == null) return null;
      return CollectionCover(
        image: Uint8List.sublistView(bytes, 4 + length),
        etag: etag,
        collectionLastChangedAt: changedAt,
      );
    } catch (_) {
      return null;
    }
  }
}

class const CoverIsNotAnImageException() implements Exception {
  @override
  String toString() => 'A cover has to be a PNG or a JPEG image.';
}

class const CoverIsTooLargeException() implements Exception {
  @override
  String toString() =>
      'A cover can be at most ${CollectionCover.maxBytes ~/ (1024 * 1024)} MiB.';
}
