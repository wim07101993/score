// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/collection_cover_media_type_model.dart'
    as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// What a collection's cover art is, without the image itself.
///
/// The image is its own resource, at `/collections/{collectionId}/cover`, and
/// this is what says whether there is one and which one it is. A collection is
/// read at every sync and a cover is changed about once in its life, so the
/// bytes are not handed over with the collection: a client fetches them when
/// `digest` is not one it already has, and not otherwise.
///
@_i2.immutable
class CollectionCover extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CollectionCover({required this.mediaType, required this.digest});

  factory CollectionCover.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'media_type', r'digest'},
      listKeys: {},
      context: r'CollectionCover',
    );
    return CollectionCover(
      mediaType: _i4.CollectionCoverMediaTypeModel.fromSimple(
        _$values[r'media_type'],
        explode: explode,
      ),
      digest: _$values[r'digest'].decodeSimpleString(
        context: r'CollectionCover.digest',
      ),
    );
  }

  factory CollectionCover.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CollectionCover');
    return CollectionCover(
      mediaType: _i4.CollectionCoverMediaTypeModel.fromJson(
        _$map[r'media_type'],
      ),
      digest: _$map[r'digest'].decodeJsonString(
        context: r'CollectionCover.digest',
      ),
    );
  }

  factory CollectionCover.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'media_type', r'digest'},
      listKeys: {},
      context: r'CollectionCover',
    );
    return CollectionCover(
      mediaType: _i4.CollectionCoverMediaTypeModel.fromForm(
        _$values[r'media_type'],
        explode: explode,
      ),
      digest: _$values[r'digest'].decodeFormString(
        context: r'CollectionCover.digest',
      ),
    );
  }

  /// What the image is, as the cover is served.
  final _i4.CollectionCoverMediaTypeModel mediaType;

  /// The SHA-256 of the image, in lower-case hex.
  ///
  /// It is what a client keeps a cover under. The same digest is the same
  /// image, so a cover that was replaced with itself is not fetched again, and
  /// a different one is a different image whatever the collection is called
  /// or when it was written.
  ///
  ///
  /// **Example**:
  /// ```
  /// 9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08
  /// ```
  final _i3.String digest;

  @_i3.override
  _i3.Object? toJson() => {
    r'media_type': mediaType.toJson(),
    r'digest': digest,
  };

  $$CollectionCoverCopyWith<CollectionCover> get copyWith =>
      _CollectionCoverCopyWith(this);

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CollectionCover &&
        other.mediaType == this.mediaType &&
        other.digest == this.digest;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([mediaType, digest]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'media_type'] = _i1.PropertyValue.scalar(mediaType.toJson());
    _$result[r'digest'] = _i1.PropertyValue.scalar(digest);
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode CollectionCover: complex types cannot be URI-encoded',
    );
  }
}

abstract class $$CollectionCoverCopyWith<$Res> {
  factory $$CollectionCoverCopyWith(CollectionCover value) =
      _CollectionCoverCopyWith<$Res>;

  $Res call({_i4.CollectionCoverMediaTypeModel? mediaType, _i3.String? digest});
  _i4.CollectionCoverMediaTypeModel get mediaType;
  _i3.String get digest;
}

class _CollectionCoverCopyWith<$Res>
    implements $$CollectionCoverCopyWith<$Res> {
  _CollectionCoverCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final CollectionCover _value;

  @_i3.override
  _i4.CollectionCoverMediaTypeModel get mediaType => _value.mediaType;

  @_i3.override
  _i3.String get digest => _value.digest;

  @_i3.override
  $Res call({
    _i3.Object? mediaType = _sentinel,
    _i3.Object? digest = _sentinel,
  }) {
    return (CollectionCover(
      mediaType: _i3.identical(mediaType, _sentinel)
          ? this.mediaType
          : (mediaType as _i4.CollectionCoverMediaTypeModel),
      digest: _i3.identical(digest, _sentinel)
          ? this.digest
          : (digest as _i3.String),
    ) as $Res);
  }
}
