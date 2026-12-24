// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i9;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i8;
import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/write_score_metadata_before_model.dart'
    as _i7;
import 'package:score_api/src/model/write_score_metadata_creators_model.dart'
    as _i6;
import 'package:score_api/src/model/write_score_metadata_movement_model.dart'
    as _i5;
import 'package:score_api/src/model/write_score_metadata_work_model.dart'
    as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// What a score says about itself, as an editor states it: the whole of it, every
/// time. A field that is left as it was is sent as it was, and an empty string or
/// an empty list says there is none.
///
/// The instruments are not here. They are read out of the music itself, and are
/// changed by uploading a different document.
///
/// Only what the editor changed is written into the document: this is compared
/// with `before`, what the editor started from, or with the score as it is
/// listed when `before` is left out.
///
@_i2.immutable
class WriteScoreMetadata extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const WriteScoreMetadata({
    required this.work,
    required this.movement,
    required this.creators,
    required this.languages,
    required this.tags,
    required this.copyright,
    required this.genres,
    this.before,
  });

  factory WriteScoreMetadata.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for WriteScoreMetadata: contains complex types',
    );
  }

  factory WriteScoreMetadata.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'WriteScoreMetadata');
    return WriteScoreMetadata(
      work: _i4.WriteScoreMetadataWorkModel.fromJson(_$map[r'work']),
      movement: _i5.WriteScoreMetadataMovementModel.fromJson(
        _$map[r'movement'],
      ),
      creators: _i6.WriteScoreMetadataCreatorsModel.fromJson(
        _$map[r'creators'],
      ),
      languages: _$map[r'languages'].decodeJsonList<_i3.String>(
        context: r'WriteScoreMetadata.languages',
      ),
      tags: _$map[r'tags'].decodeJsonList<_i3.String>(
        context: r'WriteScoreMetadata.tags',
      ),
      copyright: _$map[r'copyright'].decodeJsonString(
        context: r'WriteScoreMetadata.copyright',
      ),
      genres: _$map[r'genres'].decodeJsonList<_i3.String>(
        context: r'WriteScoreMetadata.genres',
      ),
      before: _$map[r'before'] == null
          ? null
          : _i7.WriteScoreMetadataBeforeModel.fromJson(_$map[r'before']),
    );
  }

  factory WriteScoreMetadata.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for WriteScoreMetadata: contains complex types',
    );
  }

  /// The work the score is part of.
  final _i4.WriteScoreMetadataWorkModel work;

  /// The movement within the work.
  final _i5.WriteScoreMetadataMovementModel movement;

  /// Who wrote the score, in the order they should be named. Only the
  /// composers and lyricists are written; anybody else the document credits,
  /// an arranger or a translator, is left as they are.
  ///
  final _i6.WriteScoreMetadataCreatorsModel creators;

  /// What the lyrics are in, as language codes: the two or three letters of
  /// ISO 639, and whatever narrows it down after a dash. One that is added
  /// and is not written like that is refused.
  ///
  ///
  /// **Example**:
  /// ```json
  /// [
  ///   "nl",
  ///   "pt-BR"
  /// ]
  /// ```
  final _i3.List<_i3.String> languages;

  /// The tags the score is filed under.
  ///
  /// **Example**:
  /// ```json
  /// [
  ///   "kerst",
  ///   "a cappella"
  /// ]
  /// ```
  final _i3.List<_i3.String> tags;

  /// Whose rights the score is under, a line for each `rights` element it is
  /// written as. Lines are trimmed, a blank one is dropped, and an empty
  /// string says there is none.
  ///
  ///
  /// **Example**:
  /// ```
  /// © 1958 Peer International
  /// Words © 1960 Someone
  /// ```
  final _i3.String copyright;

  /// The genres of the score, each written as a `miscellaneous-field` named
  /// `genre`.
  ///
  ///
  /// **Example**:
  /// ```json
  /// [
  ///   "Lied",
  ///   "Romantic"
  /// ]
  /// ```
  final _i3.List<_i3.String> genres;

  /// What the editor started from: the metadata as this client last knew the
  /// score to read, before the changes it is sending now. What is the same
  /// here and above is left in the document as it is, whatever the document
  /// or the listing says there, so a client whose copy is behind — or whose
  /// last write is still being answered — only ever writes what it changed.
  ///
  /// Left out, the score as it is listed is what is compared with, which is
  /// what an editor was shown only as long as nobody else wrote in between.
  ///
  final _i7.WriteScoreMetadataBeforeModel? before;

  @_i3.override
  _i3.Object? toJson() => {
    r'work': this.work.toJson(),
    r'movement': this.movement.toJson(),
    r'creators': this.creators.toJson(),
    r'languages': this.languages,
    r'tags': this.tags,
    r'copyright': this.copyright,
    r'genres': this.genres,
    if (this.before != null) r'before': this.before?.toJson(),
  };

  WriteScoreMetadata Function({
    _i4.WriteScoreMetadataWorkModel? work,
    _i5.WriteScoreMetadataMovementModel? movement,
    _i6.WriteScoreMetadataCreatorsModel? creators,
    _i3.List<_i3.String>? languages,
    _i3.List<_i3.String>? tags,
    _i3.String? copyright,
    _i3.List<_i3.String>? genres,
    _i7.WriteScoreMetadataBeforeModel? before,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i4.WriteScoreMetadataWorkModel? work,
      _i5.WriteScoreMetadataMovementModel? movement,
      _i6.WriteScoreMetadataCreatorsModel? creators,
      _i3.List<_i3.String>? languages,
      _i3.List<_i3.String>? tags,
      _i3.String? copyright,
      _i3.List<_i3.String>? genres,
      _i3.Object? before = _sentinel,
    }) => WriteScoreMetadata(
      work: work ?? this.work,
      movement: movement ?? this.movement,
      creators: creators ?? this.creators,
      languages: languages ?? this.languages,
      tags: tags ?? this.tags,
      copyright: copyright ?? this.copyright,
      genres: genres ?? this.genres,
      before: _i3.identical(before, _sentinel)
          ? this.before
          : (before as _i7.WriteScoreMetadataBeforeModel?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i8.DeepCollectionEquality();
    return other is WriteScoreMetadata &&
        other.work == this.work &&
        other.movement == this.movement &&
        other.creators == this.creators &&
        _$deepEquals.equals(other.languages, this.languages) &&
        _$deepEquals.equals(other.tags, this.tags) &&
        other.copyright == this.copyright &&
        _$deepEquals.equals(other.genres, this.genres) &&
        other.before == this.before;
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i8.DeepCollectionEquality();
    return _i3.Object.hashAll([
      this.work,
      this.movement,
      this.creators,
      deepEquals.hash(this.languages),
      deepEquals.hash(this.tags),
      this.copyright,
      deepEquals.hash(this.genres),
      this.before,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for WriteScoreMetadata: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i9.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode WriteScoreMetadata: complex types cannot be URI-encoded',
    );
  }
}
