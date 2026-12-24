// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i8;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i7;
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
    required this.languages,
    required this.copyright,
    required this.genres,
  });

  factory WriteScoreMetadataBeforeModel.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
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
      languages: _$map[r'languages'].decodeJsonList<_i3.String>(
        context: r'WriteScoreMetadataBeforeModel.languages',
      ),
      copyright: _$map[r'copyright'].decodeJsonString(
        context: r'WriteScoreMetadataBeforeModel.copyright',
      ),
      genres: _$map[r'genres'].decodeJsonList<_i3.String>(
        context: r'WriteScoreMetadataBeforeModel.genres',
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

  final _i3.List<_i3.String> languages;

  final _i3.String copyright;

  final _i3.List<_i3.String> genres;

  @_i3.override
  _i3.Object? toJson() => {
    r'work': this.work.toJson(),
    r'movement': this.movement.toJson(),
    r'creators': this.creators.toJson(),
    r'languages': this.languages,
    r'copyright': this.copyright,
    r'genres': this.genres,
  };

  WriteScoreMetadataBeforeModel Function({
    _i4.WriteScoreMetadataBeforeWorkModel? work,
    _i5.WriteScoreMetadataBeforeMovementModel? movement,
    _i6.WriteScoreMetadataBeforeCreatorsModel? creators,
    _i3.List<_i3.String>? languages,
    _i3.String? copyright,
    _i3.List<_i3.String>? genres,
  })
  get copyWith {
    return ({
      _i4.WriteScoreMetadataBeforeWorkModel? work,
      _i5.WriteScoreMetadataBeforeMovementModel? movement,
      _i6.WriteScoreMetadataBeforeCreatorsModel? creators,
      _i3.List<_i3.String>? languages,
      _i3.String? copyright,
      _i3.List<_i3.String>? genres,
    }) => WriteScoreMetadataBeforeModel(
      work: work ?? this.work,
      movement: movement ?? this.movement,
      creators: creators ?? this.creators,
      languages: languages ?? this.languages,
      copyright: copyright ?? this.copyright,
      genres: genres ?? this.genres,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i7.DeepCollectionEquality();
    return other is WriteScoreMetadataBeforeModel &&
        other.work == this.work &&
        other.movement == this.movement &&
        other.creators == this.creators &&
        _$deepEquals.equals(other.languages, this.languages) &&
        other.copyright == this.copyright &&
        _$deepEquals.equals(other.genres, this.genres);
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i7.DeepCollectionEquality();
    return _i3.Object.hashAll([
      this.work,
      this.movement,
      this.creators,
      deepEquals.hash(this.languages),
      this.copyright,
      deepEquals.hash(this.genres),
    ]);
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
    required _i8.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode WriteScoreMetadataBeforeModel: complex types cannot be URI-encoded',
    );
  }
}
