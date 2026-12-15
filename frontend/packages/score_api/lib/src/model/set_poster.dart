// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/set_poster_media_type_model.dart' as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// The poster of a gig, as the set says it has one: what it is and how big it is,
/// never the picture itself.
///
/// The picture is at `/sets/{setId}/poster`, and it is fetched on its own because
/// it is a thousand times the size of everything else about the set. A set is
/// synced every time it changes, which is every time a song is moved; the poster
/// changes about once per gig. So a set carries enough to tell whether the
/// picture a client already has is the one that is up, and nothing more.
///
@_i2.immutable
class SetPoster extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const SetPoster({
    required this.mediaType,
    required this.width,
    required this.height,
    required this.digest,
  });

  factory SetPoster.fromSimple(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'media_type', r'width', r'height', r'digest'},
      listKeys: {},
      context: r'SetPoster',
    );
    return SetPoster(
      mediaType: _i4.SetPosterMediaTypeModel.fromSimple(
        _$values[r'media_type'],
        explode: explode,
      ),
      width: _$values[r'width'].decodeSimpleInt(context: r'SetPoster.width'),
      height: _$values[r'height'].decodeSimpleInt(context: r'SetPoster.height'),
      digest: _$values[r'digest'].decodeSimpleString(
        context: r'SetPoster.digest',
      ),
    );
  }

  factory SetPoster.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'SetPoster');
    return SetPoster(
      mediaType: _i4.SetPosterMediaTypeModel.fromJson(_$map[r'media_type']),
      width: _$map[r'width'].decodeJsonInt(context: r'SetPoster.width'),
      height: _$map[r'height'].decodeJsonInt(context: r'SetPoster.height'),
      digest: _$map[r'digest'].decodeJsonString(context: r'SetPoster.digest'),
    );
  }

  factory SetPoster.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'media_type', r'width', r'height', r'digest'},
      listKeys: {},
      context: r'SetPoster',
    );
    return SetPoster(
      mediaType: _i4.SetPosterMediaTypeModel.fromForm(
        _$values[r'media_type'],
        explode: explode,
      ),
      width: _$values[r'width'].decodeFormInt(context: r'SetPoster.width'),
      height: _$values[r'height'].decodeFormInt(context: r'SetPoster.height'),
      digest: _$values[r'digest'].decodeFormString(
        context: r'SetPoster.digest',
      ),
    );
  }

  /// What the picture is stored as, which is what it was uploaded as and what
  /// `/sets/{setId}/poster` answers in.
  ///
  ///
  /// **Example**:
  /// ```
  /// image/jpeg
  /// ```
  final _i4.SetPosterMediaTypeModel mediaType;

  /// How wide the picture is, in pixels. Together with `height` it is the
  /// shape of the poster, which a client can lay out before it has the
  /// picture: a poster is usually portrait, but not always.
  ///
  ///
  /// **Example**:
  /// ```json
  /// 1240
  /// ```
  final _i3.int width;

  /// How high the picture is, in pixels.
  ///
  /// **Example**:
  /// ```json
  /// 1754
  /// ```
  final _i3.int height;

  /// The SHA-256 of the picture, in lower-case hex.
  ///
  /// It names this picture and no other, so a client that has kept the
  /// picture under its digest knows it still has the right one without asking,
  /// and one that sees a digest it has not kept knows the poster was replaced.
  /// Uploading the same picture again leaves it the same.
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
    r'width': width,
    r'height': height,
    r'digest': digest,
  };

  $$SetPosterCopyWith<SetPoster> get copyWith => _SetPosterCopyWith(this);

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is SetPoster &&
        other.mediaType == this.mediaType &&
        other.width == this.width &&
        other.height == this.height &&
        other.digest == this.digest;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([mediaType, width, height, digest]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'media_type'] = _i1.PropertyValue.scalar(mediaType.toJson());
    _$result[r'width'] = _i1.PropertyValue.scalar(width.toString());
    _$result[r'height'] = _i1.PropertyValue.scalar(height.toString());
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
      r'Cannot uriEncode SetPoster: complex types cannot be URI-encoded',
    );
  }
}

abstract class $$SetPosterCopyWith<$Res> {
  factory $$SetPosterCopyWith(SetPoster value) = _SetPosterCopyWith<$Res>;

  $Res call({
    _i4.SetPosterMediaTypeModel? mediaType,
    _i3.int? width,
    _i3.int? height,
    _i3.String? digest,
  });
  _i4.SetPosterMediaTypeModel get mediaType;
  _i3.int get width;
  _i3.int get height;
  _i3.String get digest;
}

class _SetPosterCopyWith<$Res> implements $$SetPosterCopyWith<$Res> {
  _SetPosterCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final SetPoster _value;

  @_i3.override
  _i4.SetPosterMediaTypeModel get mediaType => _value.mediaType;

  @_i3.override
  _i3.int get width => _value.width;

  @_i3.override
  _i3.int get height => _value.height;

  @_i3.override
  _i3.String get digest => _value.digest;

  @_i3.override
  $Res call({
    _i3.Object? mediaType = _sentinel,
    _i3.Object? width = _sentinel,
    _i3.Object? height = _sentinel,
    _i3.Object? digest = _sentinel,
  }) {
    return (SetPoster(
      mediaType: _i3.identical(mediaType, _sentinel)
          ? this.mediaType
          : (mediaType as _i4.SetPosterMediaTypeModel),
      width: _i3.identical(width, _sentinel) ? this.width : (width as _i3.int),
      height: _i3.identical(height, _sentinel)
          ? this.height
          : (height as _i3.int),
      digest: _i3.identical(digest, _sentinel)
          ? this.digest
          : (digest as _i3.String),
    ) as $Res);
  }
}
