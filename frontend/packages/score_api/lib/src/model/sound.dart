// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// The sounds of one instrument, as they are listed: everything but the
/// recordings.
///
@_i2.immutable
class Sound extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Sound({required this.name, required this.size, required this.digest});

  factory Sound.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'name', r'size', r'digest'},
      listKeys: {},
      context: r'Sound',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return Sound(
      name: _$values[r'name'].decodeSimpleString(context: r'Sound.name'),
      size: _$values[r'size'].decodeSimpleInt(context: r'Sound.size'),
      digest: _$values[r'digest'].decodeSimpleString(context: r'Sound.digest'),
    );
  }

  factory Sound.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Sound');
    return Sound(
      name: _$map[r'name'].decodeJsonString(context: r'Sound.name'),
      size: _$map[r'size'].decodeJsonInt(context: r'Sound.size'),
      digest: _$map[r'digest'].decodeJsonString(context: r'Sound.digest'),
    );
  }

  factory Sound.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'name', r'size', r'digest'},
      listKeys: {},
      context: r'Sound',
    );
    return Sound(
      name: _$values[r'name'].decodeFormString(context: r'Sound.name'),
      size: _$values[r'size'].decodeFormInt(context: r'Sound.size'),
      digest: _$values[r'digest'].decodeFormString(context: r'Sound.digest'),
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

  @_i3.override
  _i3.Object? toJson() => {
    r'name': this.name,
    r'size': this.size,
    r'digest': this.digest,
  };

  Sound Function({_i3.String? name, _i3.int? size, _i3.String? digest})
  get copyWith {
    return ({_i3.String? name, _i3.int? size, _i3.String? digest}) => Sound(
      name: name ?? this.name,
      size: size ?? this.size,
      digest: digest ?? this.digest,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is Sound &&
        other.name == this.name &&
        other.size == this.size &&
        other.digest == this.digest;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.name, this.size, this.digest]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'name'] = _i1.PropertyValue.scalar(this.name);
    _$result[r'size'] = _i1.PropertyValue.scalar(this.size.toString());
    _$result[r'digest'] = _i1.PropertyValue.scalar(this.digest);
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i4.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Sound: complex types cannot be URI-encoded',
    );
  }
}
