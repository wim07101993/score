// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// A link as whoever makes it states it: how long it is to work. Which score it
/// opens is in the path, and what it is called is the server's to say.
///
@_i2.immutable
class WriteLink extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const WriteLink({required this.expiresInDays});

  factory WriteLink.fromSimple(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'expires_in_days'},
      listKeys: {},
      context: r'WriteLink',
    );
    return WriteLink(
      expiresInDays: _$values[r'expires_in_days'].decodeSimpleInt(
        context: r'WriteLink.expires_in_days',
      ),
    );
  }

  factory WriteLink.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'WriteLink');
    return WriteLink(
      expiresInDays: _$map[r'expires_in_days'].decodeJsonInt(
        context: r'WriteLink.expires_in_days',
      ),
    );
  }

  factory WriteLink.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'expires_in_days'},
      listKeys: {},
      context: r'WriteLink',
    );
    return WriteLink(
      expiresInDays: _$values[r'expires_in_days'].decodeFormInt(
        context: r'WriteLink.expires_in_days',
      ),
    );
  }

  /// How many days the link works for, counted from the moment it is made.
  ///
  /// It is a number of days rather than a moment, so that it is the server's
  /// clock that says when the link runs out and a device with the wrong time
  /// cannot make one that is already over, or one that lasts a year. A link
  /// that never runs out cannot be asked for, and neither can one that
  /// outlives a month: it is for handing a score to somebody for now, and
  /// whoever still needs it later is given another.
  ///
  ///
  /// **Example**:
  /// ```json
  /// 7
  /// ```
  final _i3.int expiresInDays;

  @_i3.override
  _i3.Object? toJson() => {r'expires_in_days': expiresInDays};

  $$WriteLinkCopyWith<WriteLink> get copyWith => _WriteLinkCopyWith(this);

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is WriteLink && other.expiresInDays == this.expiresInDays;
  }

  @_i3.override
  _i3.int get hashCode => expiresInDays.hashCode;

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'expires_in_days'] = _i1.PropertyValue.scalar(
      expiresInDays.toString(),
    );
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
      r'Cannot uriEncode WriteLink: complex types cannot be URI-encoded',
    );
  }
}

abstract class $$WriteLinkCopyWith<$Res> {
  factory $$WriteLinkCopyWith(WriteLink value) = _WriteLinkCopyWith<$Res>;

  $Res call({_i3.int? expiresInDays});
  _i3.int get expiresInDays;
}

class _WriteLinkCopyWith<$Res> implements $$WriteLinkCopyWith<$Res> {
  _WriteLinkCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final WriteLink _value;

  @_i3.override
  _i3.int get expiresInDays => _value.expiresInDays;

  @_i3.override
  $Res call({_i3.Object? expiresInDays = _sentinel}) {
    return (WriteLink(
      expiresInDays: _i3.identical(expiresInDays, _sentinel)
          ? this.expiresInDays
          : (expiresInDays as _i3.int),
    ) as $Res);
  }
}
