// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i7;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/write_score_metadata_before_creators_model.dart'
    as _i6;
import 'package:score_api/src/model/write_score_metadata_before_movement_model.dart'
    as _i5;
import 'package:score_api/src/model/write_score_metadata_before_work_model.dart'
    as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// What the editor started from: the metadata as this client last knew the
/// score to read, before the changes it is sending now. What is the same
/// here and above is left in the document as it is, whatever the document
/// or the listing says there, so a client whose copy is behind — or whose
/// last write is still being answered — only ever writes what it changed.
///
/// Left out, the score as it is listed is what is compared with, which is
/// what an editor was shown only as long as nobody else wrote in between.
///
@_i2.immutable
class WriteScoreMetadataBeforeModel extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const WriteScoreMetadataBeforeModel({
    required this.work,
    required this.movement,
    required this.creators,
    required this.copyright,
  });

  factory WriteScoreMetadataBeforeModel.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for WriteScoreMetadataBeforeModel: contains complex types',
    );
  }

  factory WriteScoreMetadataBeforeModel.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'WriteScoreMetadataBeforeModel');
    return WriteScoreMetadataBeforeModel(
      work: _i4.WriteScoreMetadataBeforeWorkModel.fromJson(_$map[r'work']),
      movement: _i5.WriteScoreMetadataBeforeMovementModel.fromJson(
        _$map[r'movement'],
      ),
      creators: _i6.WriteScoreMetadataBeforeCreatorsModel.fromJson(
        _$map[r'creators'],
      ),
      copyright: _$map[r'copyright'].decodeJsonString(
        context: r'WriteScoreMetadataBeforeModel.copyright',
      ),
    );
  }

  factory WriteScoreMetadataBeforeModel.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for WriteScoreMetadataBeforeModel: contains complex types',
    );
  }

  final _i4.WriteScoreMetadataBeforeWorkModel work;

  final _i5.WriteScoreMetadataBeforeMovementModel movement;

  final _i6.WriteScoreMetadataBeforeCreatorsModel creators;

  final _i3.String copyright;

  @_i3.override
  _i3.Object? toJson() => {
    r'work': work.toJson(),
    r'movement': movement.toJson(),
    r'creators': creators.toJson(),
    r'copyright': copyright,
  };

  $$WriteScoreMetadataBeforeModelCopyWith<WriteScoreMetadataBeforeModel>
  get copyWith => _WriteScoreMetadataBeforeModelCopyWith(this);

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is WriteScoreMetadataBeforeModel &&
        other.work == this.work &&
        other.movement == this.movement &&
        other.creators == this.creators &&
        other.copyright == this.copyright;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([work, movement, creators, copyright]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for WriteScoreMetadataBeforeModel: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i7.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode WriteScoreMetadataBeforeModel: complex types cannot be URI-encoded',
    );
  }
}

abstract class $$WriteScoreMetadataBeforeModelCopyWith<$Res> {
  factory $$WriteScoreMetadataBeforeModelCopyWith(
    WriteScoreMetadataBeforeModel value,
  ) = _WriteScoreMetadataBeforeModelCopyWith<$Res>;

  $Res call({
    _i4.WriteScoreMetadataBeforeWorkModel? work,
    _i5.WriteScoreMetadataBeforeMovementModel? movement,
    _i6.WriteScoreMetadataBeforeCreatorsModel? creators,
    _i3.String? copyright,
  });
  _i4.WriteScoreMetadataBeforeWorkModel get work;
  _i5.WriteScoreMetadataBeforeMovementModel get movement;
  _i6.WriteScoreMetadataBeforeCreatorsModel get creators;
  _i3.String get copyright;
}

class _WriteScoreMetadataBeforeModelCopyWith<$Res>
    implements $$WriteScoreMetadataBeforeModelCopyWith<$Res> {
  _WriteScoreMetadataBeforeModelCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final WriteScoreMetadataBeforeModel _value;

  @_i3.override
  _i4.WriteScoreMetadataBeforeWorkModel get work => _value.work;

  @_i3.override
  _i5.WriteScoreMetadataBeforeMovementModel get movement => _value.movement;

  @_i3.override
  _i6.WriteScoreMetadataBeforeCreatorsModel get creators => _value.creators;

  @_i3.override
  _i3.String get copyright => _value.copyright;

  @_i3.override
  $Res call({
    _i3.Object? work = _sentinel,
    _i3.Object? movement = _sentinel,
    _i3.Object? creators = _sentinel,
    _i3.Object? copyright = _sentinel,
  }) {
    return (WriteScoreMetadataBeforeModel(
      work: _i3.identical(work, _sentinel)
          ? this.work
          : (work as _i4.WriteScoreMetadataBeforeWorkModel),
      movement: _i3.identical(movement, _sentinel)
          ? this.movement
          : (movement as _i5.WriteScoreMetadataBeforeMovementModel),
      creators: _i3.identical(creators, _sentinel)
          ? this.creators
          : (creators as _i6.WriteScoreMetadataBeforeCreatorsModel),
      copyright: _i3.identical(copyright, _sentinel)
          ? this.copyright
          : (copyright as _i3.String),
    ) as $Res);
  }
}
