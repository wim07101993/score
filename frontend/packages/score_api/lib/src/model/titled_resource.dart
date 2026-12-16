// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// A set or collection named by its id and its title, for when an answer has to
/// say which one it means and a person has to recognise it.
///
@_i2.immutable
class TitledResource extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const TitledResource({required this.id, required this.title});

  factory TitledResource.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'id', r'title'},
      listKeys: {},
      context: r'TitledResource',
    );
    return TitledResource(
      id: _$values[r'id'].decodeSimpleString(context: r'TitledResource.id'),
      title: _$values[r'title'].decodeSimpleString(
        context: r'TitledResource.title',
      ),
    );
  }

  factory TitledResource.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'TitledResource');
    return TitledResource(
      id: _$map[r'id'].decodeJsonString(context: r'TitledResource.id'),
      title: _$map[r'title'].decodeJsonString(context: r'TitledResource.title'),
    );
  }

  factory TitledResource.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'id', r'title'},
      listKeys: {},
      context: r'TitledResource',
    );
    return TitledResource(
      id: _$values[r'id'].decodeFormString(context: r'TitledResource.id'),
      title: _$values[r'title'].decodeFormString(
        context: r'TitledResource.title',
      ),
    );
  }

  /// The id the set or collection is stored under.
  final _i3.String id;

  /// What its owner calls it. Empty when they have not called it anything.
  ///
  /// **Example**:
  /// ```
  /// Friday at the Lantern
  /// ```
  final _i3.String title;

  @_i3.override
  _i3.Object? toJson() => {r'id': id, r'title': title};

  $$TitledResourceCopyWith<TitledResource> get copyWith =>
      _TitledResourceCopyWith(this);

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is TitledResource &&
        other.id == this.id &&
        other.title == this.title;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([id, title]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'id'] = _i1.PropertyValue.scalar(id);
    _$result[r'title'] = _i1.PropertyValue.scalar(title);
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
      r'Cannot uriEncode TitledResource: complex types cannot be URI-encoded',
    );
  }
}

abstract class $$TitledResourceCopyWith<$Res> {
  factory $$TitledResourceCopyWith(TitledResource value) =
      _TitledResourceCopyWith<$Res>;

  $Res call({_i3.String? id, _i3.String? title});
  _i3.String get id;
  _i3.String get title;
}

class _TitledResourceCopyWith<$Res> implements $$TitledResourceCopyWith<$Res> {
  _TitledResourceCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final TitledResource _value;

  @_i3.override
  _i3.String get id => _value.id;

  @_i3.override
  _i3.String get title => _value.title;

  @_i3.override
  $Res call({_i3.Object? id = _sentinel, _i3.Object? title = _sentinel}) {
    return (TitledResource(
      id: _i3.identical(id, _sentinel) ? this.id : (id as _i3.String),
      title: _i3.identical(title, _sentinel)
          ? this.title
          : (title as _i3.String),
    ) as $Res);
  }
}
