import 'package:score/helpers/json_map_extensions.dart';

/// Which cover art a collection has, without the image itself.
///
/// A collection is read at every sync and its cover is changed about once in
/// its life, so the image is not handed over with it. The digest is what the
/// image is kept under on this device: a cover whose digest is already here is
/// not fetched again, and a new one is a different digest.
class const CollectionCover({
  required final String digest,
  required final String mediaType,
}) {
  /// What is stored here, or nothing for a cover that does not say which image
  /// it is. The digest names a file on this device, so anything that is not a
  /// digest is not taken as one.
  static CollectionCover? fromJson(Map json) {
    final digest = json.get<String>('digest');
    final mediaType = json.get<String>('media_type');
    if (digest == null || !_digestPattern.hasMatch(digest)) return null;
    if (mediaType == null) return null;
    return CollectionCover(digest: digest, mediaType: mediaType);
  }

  static final _digestPattern = RegExp(r'^[0-9a-f]{64}$');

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

  @override
  bool operator ==(Object other) =>
      other is CollectionCover &&
      other.digest == digest &&
      other.mediaType == mediaType;

  @override
  int get hashCode => Object.hash(digest, mediaType);

  Map<String, Object?> toJson() => {
    'digest': digest,
    'media_type': mediaType,
  };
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
