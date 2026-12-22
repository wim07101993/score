// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class WriteScoreMetadataBeforeWorkModel extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const WriteScoreMetadataBeforeWorkModel({
    required this.title,
    required this.number,
  });

  factory WriteScoreMetadataBeforeWorkModel.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'title', r'number'},
      listKeys: {},
      context: r'WriteScoreMetadataBeforeWorkModel',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return WriteScoreMetadataBeforeWorkModel(
      title: _$values[r'title'].decodeSimpleString(
        context: r'WriteScoreMetadataBeforeWorkModel.title',
      ),
      number: _$values[r'number'].decodeSimpleString(
        context: r'WriteScoreMetadataBeforeWorkModel.number',
      ),
    );
  }

  factory WriteScoreMetadataBeforeWorkModel.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'WriteScoreMetadataBeforeWorkModel');
    return WriteScoreMetadataBeforeWorkModel(
      title: _$map[r'title'].decodeJsonString(
        context: r'WriteScoreMetadataBeforeWorkModel.title',
      ),
      number: _$map[r'number'].decodeJsonString(
        context: r'WriteScoreMetadataBeforeWorkModel.number',
      ),
    );
  }

  factory WriteScoreMetadataBeforeWorkModel.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'title', r'number'},
      listKeys: {},
      context: r'WriteScoreMetadataBeforeWorkModel',
    );
    return WriteScoreMetadataBeforeWorkModel(
      title: _$values[r'title'].decodeFormString(
        context: r'WriteScoreMetadataBeforeWorkModel.title',
      ),
      number: _$values[r'number'].decodeFormString(
        context: r'WriteScoreMetadataBeforeWorkModel.number',
      ),
    );
  }

  final _i3.String title;

  final _i3.String number;

  @_i3.override
  _i3.Object? toJson() => {r'title': this.title, r'number': this.number};

  WriteScoreMetadataBeforeWorkModel Function({
    _i3.String? title,
    _i3.String? number,
  })
  get copyWith {
    return ({_i3.String? title, _i3.String? number}) =>
        WriteScoreMetadataBeforeWorkModel(
          title: title ?? this.title,
          number: number ?? this.number,
        );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is WriteScoreMetadataBeforeWorkModel &&
        other.title == this.title &&
        other.number == this.number;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.title, this.number]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'title'] = _i1.PropertyValue.scalar(this.title);
    _$result[r'number'] = _i1.PropertyValue.scalar(this.number);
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
      r'Cannot uriEncode WriteScoreMetadataBeforeWorkModel: complex types cannot be URI-encoded',
    );
  }
}
