// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i5;
import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/sound_credit.dart' as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// The sounds of one instrument, as they are listed: everything but the
/// recordings.
///
@_i2.immutable
class Sound extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Sound({
    required this.name,
    required this.size,
    required this.digest,
    required this.format,
    required this.credits,
  });

  factory Sound.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for Sound: contains complex types',
    );
  }

  factory Sound.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Sound');
    return Sound(
      name: _$map[r'name'].decodeJsonString(context: r'Sound.name'),
      size: _$map[r'size'].decodeJsonInt(context: r'Sound.size'),
      digest: _$map[r'digest'].decodeJsonString(context: r'Sound.digest'),
      format: _$map[r'format'].decodeJsonInt(context: r'Sound.format'),
      credits: _$map[r'credits']
          .decodeJsonList<_i3.Object?>(context: r'Sound.credits')
          .map(_i4.SoundCredit.fromJson)
          .toList(),
    );
  }

  factory Sound.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for Sound: contains complex types',
    );
  }

  /// Which instrument it is, and the name it is fetched under.
  ///
  /// **Example**:
  /// ```
  /// altoSaxophone
  /// ```
  final _i3.String name;

  /// How large the file is, in bytes.
  ///
  /// **Example**:
  /// ```json
  /// 2004664
  /// ```
  final _i3.int size;

  /// The SHA-256 of the file, in lower-case hex. The same digest is the same
  /// file; it is the tag the file is served under as well.
  ///
  ///
  /// **Example**:
  /// ```
  /// 9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08
  /// ```
  final _i3.String digest;

  /// Which version of the format the file is written in. A client leaves alone
  /// what is written in a version it does not know.
  ///
  ///
  /// **Example**:
  /// ```json
  /// 1
  /// ```
  final _i3.int format;

  /// Whose recordings these are, and under what licence. To be shown by every
  /// client that plays them.
  ///
  final _i3.List<_i4.SoundCredit> credits;

  @_i3.override
  _i3.Object? toJson() => {
    r'name': this.name,
    r'size': this.size,
    r'digest': this.digest,
    r'format': this.format,
    r'credits': this.credits.map((e) => e.toJson()).toList(),
  };

  Sound Function({
    _i3.String? name,
    _i3.int? size,
    _i3.String? digest,
    _i3.int? format,
    _i3.List<_i4.SoundCredit>? credits,
  })
  get copyWith {
    return ({
      _i3.String? name,
      _i3.int? size,
      _i3.String? digest,
      _i3.int? format,
      _i3.List<_i4.SoundCredit>? credits,
    }) => Sound(
      name: name ?? this.name,
      size: size ?? this.size,
      digest: digest ?? this.digest,
      format: format ?? this.format,
      credits: credits ?? this.credits,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i5.DeepCollectionEquality();
    return other is Sound &&
        other.name == this.name &&
        other.size == this.size &&
        other.digest == this.digest &&
        other.format == this.format &&
        _$deepEquals.equals(other.credits, this.credits);
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i5.DeepCollectionEquality();
    return _i3.Object.hashAll([
      this.name,
      this.size,
      this.digest,
      this.format,
      deepEquals.hash(this.credits),
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for Sound: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Sound: complex types cannot be URI-encoded',
    );
  }
}
