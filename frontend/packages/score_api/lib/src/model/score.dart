// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i8;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i7;
import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/score_creators_model.dart' as _i6;
import 'package:score_api/src/model/score_movement_model.dart' as _i5;
import 'package:score_api/src/model/score_work_model.dart' as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// The metadata of a score, extracted from its MusicXML document when it is
/// uploaded and written back into it when an editor corrects it. The tags are
/// the exception: they are kept here only.
///
@_i2.immutable
class Score extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Score({
    required this.id,
    required this.work,
    required this.movement,
    required this.creators,
    required this.languages,
    required this.instruments,
    required this.lastChangedAt,
    required this.tags,
    required this.copyright,
    required this.genres,
    required this.isFavourite,
  });

  factory Score.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for Score: contains complex types',
    );
  }

  factory Score.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Score');
    return Score(
      id: _$map[r'id'].decodeJsonString(context: r'Score.id'),
      work: _i4.ScoreWorkModel.fromJson(_$map[r'work']),
      movement: _i5.ScoreMovementModel.fromJson(_$map[r'movement']),
      creators: _i6.ScoreCreatorsModel.fromJson(_$map[r'creators']),
      languages: _$map[r'languages'].decodeJsonList<_i3.String>(
        context: r'Score.languages',
      ),
      instruments: _$map[r'instruments'].decodeJsonList<_i3.String>(
        context: r'Score.instruments',
      ),
      lastChangedAt: _$map[r'last_changed_at'].decodeJsonDateTime(
        context: r'Score.last_changed_at',
      ),
      tags: _$map[r'tags'].decodeJsonList<_i3.String>(context: r'Score.tags'),
      copyright: _$map[r'copyright'].decodeJsonString(
        context: r'Score.copyright',
      ),
      genres: _$map[r'genres'].decodeJsonList<_i3.String>(
        context: r'Score.genres',
      ),
      isFavourite: _$map[r'is_favourite'].decodeJsonBool(
        context: r'Score.is_favourite',
      ),
    );
  }

  factory Score.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for Score: contains complex types',
    );
  }

  /// The id the score was stored under.
  final _i3.String id;

  /// The work the score is part of. Empty strings when the document names none.
  final _i4.ScoreWorkModel work;

  /// The movement within the work. Empty strings when the document names none.
  final _i5.ScoreMovementModel movement;

  /// Who wrote the score.
  final _i6.ScoreCreatorsModel creators;

  /// The languages of the lyrics: each one a `lyric-language` in the
  /// `defaults` of the document names, once.
  ///
  ///
  /// **Example**:
  /// ```json
  /// [
  ///   "nl"
  /// ]
  /// ```
  final _i3.List<_i3.String> languages;

  /// The instruments the score is written for.
  ///
  /// **Example**:
  /// ```json
  /// [
  ///   "voice.vocals",
  ///   "keyboard.piano"
  /// ]
  /// ```
  final _i3.List<_i3.String> instruments;

  /// When the score was last uploaded, or its metadata last corrected.
  final _i3.DateTime lastChangedAt;

  /// The tags the score is filed under.
  final _i3.List<_i3.String> tags;

  /// Whose rights the score is under: what the `rights` elements of its
  /// document say, a line for each, without the space around them and without
  /// the blank ones. An empty string when it says nothing.
  ///
  ///
  /// **Example**:
  /// ```
  /// © 1958 Peer International
  /// ```
  final _i3.String copyright;

  /// The genres of the score: what the `miscellaneous-field`s named `genre` in
  /// the `identification` of its document say, each once and without the space
  /// around it.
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

  /// Whether the score is one of the caller's favourites. It is the caller's
  /// alone: somebody else reading the same score is told about their own.
  ///
  final _i3.bool isFavourite;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'work': this.work.toJson(),
    r'movement': this.movement.toJson(),
    r'creators': this.creators.toJson(),
    r'languages': this.languages,
    r'instruments': this.instruments,
    r'last_changed_at': this.lastChangedAt.toTimeZonedIso8601String(),
    r'tags': this.tags,
    r'copyright': this.copyright,
    r'genres': this.genres,
    r'is_favourite': this.isFavourite,
  };

  Score Function({
    _i3.String? id,
    _i4.ScoreWorkModel? work,
    _i5.ScoreMovementModel? movement,
    _i6.ScoreCreatorsModel? creators,
    _i3.List<_i3.String>? languages,
    _i3.List<_i3.String>? instruments,
    _i3.DateTime? lastChangedAt,
    _i3.List<_i3.String>? tags,
    _i3.String? copyright,
    _i3.List<_i3.String>? genres,
    _i3.bool? isFavourite,
  })
  get copyWith {
    return ({
      _i3.String? id,
      _i4.ScoreWorkModel? work,
      _i5.ScoreMovementModel? movement,
      _i6.ScoreCreatorsModel? creators,
      _i3.List<_i3.String>? languages,
      _i3.List<_i3.String>? instruments,
      _i3.DateTime? lastChangedAt,
      _i3.List<_i3.String>? tags,
      _i3.String? copyright,
      _i3.List<_i3.String>? genres,
      _i3.bool? isFavourite,
    }) => Score(
      id: id ?? this.id,
      work: work ?? this.work,
      movement: movement ?? this.movement,
      creators: creators ?? this.creators,
      languages: languages ?? this.languages,
      instruments: instruments ?? this.instruments,
      lastChangedAt: lastChangedAt ?? this.lastChangedAt,
      tags: tags ?? this.tags,
      copyright: copyright ?? this.copyright,
      genres: genres ?? this.genres,
      isFavourite: isFavourite ?? this.isFavourite,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i7.DeepCollectionEquality();
    return other is Score &&
        other.id == this.id &&
        other.work == this.work &&
        other.movement == this.movement &&
        other.creators == this.creators &&
        _$deepEquals.equals(other.languages, this.languages) &&
        _$deepEquals.equals(other.instruments, this.instruments) &&
        other.lastChangedAt == this.lastChangedAt &&
        _$deepEquals.equals(other.tags, this.tags) &&
        other.copyright == this.copyright &&
        _$deepEquals.equals(other.genres, this.genres) &&
        other.isFavourite == this.isFavourite;
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i7.DeepCollectionEquality();
    return _i3.Object.hashAll([
      this.id,
      this.work,
      this.movement,
      this.creators,
      deepEquals.hash(this.languages),
      deepEquals.hash(this.instruments),
      this.lastChangedAt,
      deepEquals.hash(this.tags),
      this.copyright,
      deepEquals.hash(this.genres),
      this.isFavourite,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for Score: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i8.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Score: complex types cannot be URI-encoded',
    );
  }
}
