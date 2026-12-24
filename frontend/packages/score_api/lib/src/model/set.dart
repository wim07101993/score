// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i5;
import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/set_entry.dart' as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// A playlist for a gig: an ordered list of scores, each with the key it is
/// played in and the parts that are on screen.
///
/// A set says how a score is played, never what it is. Nothing in it changes a
/// score, and two sets can play the same score in different keys without either
/// of them changing it.
///
@_i2.immutable
class Set extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Set({
    required this.id,
    required this.title,
    required this.description,
    required this.entries,
    required this.sharedWith,
    required this.isOwner,
    required this.isFavourite,
    required this.hasPoster,
    required this.lastChangedAt,
  });

  factory Set.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for Set: contains complex types',
    );
  }

  factory Set.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Set');
    return Set(
      id: _$map[r'id'].decodeJsonString(context: r'Set.id'),
      title: _$map[r'title'].decodeJsonString(context: r'Set.title'),
      description: _$map[r'description'].decodeJsonString(
        context: r'Set.description',
      ),
      entries: _$map[r'entries']
          .decodeJsonList<_i3.Object?>(context: r'Set.entries')
          .map(_i4.SetEntry.fromJson)
          .toList(),
      sharedWith: _$map[r'shared_with'].decodeJsonList<_i3.String>(
        context: r'Set.shared_with',
      ),
      isOwner: _$map[r'is_owner'].decodeJsonBool(context: r'Set.is_owner'),
      isFavourite: _$map[r'is_favourite'].decodeJsonBool(
        context: r'Set.is_favourite',
      ),
      hasPoster: _$map[r'has_poster'].decodeJsonBool(
        context: r'Set.has_poster',
      ),
      lastChangedAt: _$map[r'last_changed_at'].decodeJsonDateTime(
        context: r'Set.last_changed_at',
      ),
    );
  }

  factory Set.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for Set: contains complex types',
    );
  }

  /// The id the set was stored under.
  final _i3.String id;

  /// **Example**:
  /// ```
  /// Zomerbar 12 juli
  /// ```
  final _i3.String title;

  /// Whatever the player needs to remember about the gig as a whole.
  final _i3.String description;

  /// The scores that are played, in playing order.
  final _i3.List<_i4.SetEntry> entries;

  /// The addresses the set is readable by.
  ///
  /// Only filled in for the owner; for everyone else it is empty. Who else
  /// someone shares with is not the business of the people they share with.
  ///
  ///
  /// **Example**:
  /// ```json
  /// [
  ///   "bas@example.com"
  /// ]
  /// ```
  final _i3.List<_i3.String> sharedWith;

  /// Whether this set is the caller's to change. A set that is only shared
  /// with the caller can be read but not written or deleted.
  ///
  final _i3.bool isOwner;

  /// Whether the set is one of the caller's favourites. It is the caller's
  /// alone: somebody else reading the same set is told about their own.
  ///
  final _i3.bool isFavourite;

  /// Whether the gig has a poster, and nothing else about it.
  ///
  /// The poster is a resource of its own, at `/sets/{setId}/poster`, and a
  /// set never carries any of it: a set is synced every time a song is moved,
  /// and its poster changes about once per gig. Putting up a poster,
  /// replacing it or taking it down is a change to the set all the same, so
  /// a client hears that there is something to look at the way it hears
  /// about anything else the set says — and asks the poster itself whether
  /// the picture it kept is still the one that is up.
  ///
  final _i3.bool hasPoster;

  /// When the set was last written.
  final _i3.DateTime lastChangedAt;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'title': this.title,
    r'description': this.description,
    r'entries': this.entries.map((e) => e.toJson()).toList(),
    r'shared_with': this.sharedWith,
    r'is_owner': this.isOwner,
    r'is_favourite': this.isFavourite,
    r'has_poster': this.hasPoster,
    r'last_changed_at': this.lastChangedAt.toTimeZonedIso8601String(),
  };

  Set Function({
    _i3.String? id,
    _i3.String? title,
    _i3.String? description,
    _i3.List<_i4.SetEntry>? entries,
    _i3.List<_i3.String>? sharedWith,
    _i3.bool? isOwner,
    _i3.bool? isFavourite,
    _i3.bool? hasPoster,
    _i3.DateTime? lastChangedAt,
  })
  get copyWith {
    return ({
      _i3.String? id,
      _i3.String? title,
      _i3.String? description,
      _i3.List<_i4.SetEntry>? entries,
      _i3.List<_i3.String>? sharedWith,
      _i3.bool? isOwner,
      _i3.bool? isFavourite,
      _i3.bool? hasPoster,
      _i3.DateTime? lastChangedAt,
    }) => Set(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      entries: entries ?? this.entries,
      sharedWith: sharedWith ?? this.sharedWith,
      isOwner: isOwner ?? this.isOwner,
      isFavourite: isFavourite ?? this.isFavourite,
      hasPoster: hasPoster ?? this.hasPoster,
      lastChangedAt: lastChangedAt ?? this.lastChangedAt,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i5.DeepCollectionEquality();
    return other is Set &&
        other.id == this.id &&
        other.title == this.title &&
        other.description == this.description &&
        _$deepEquals.equals(other.entries, this.entries) &&
        _$deepEquals.equals(other.sharedWith, this.sharedWith) &&
        other.isOwner == this.isOwner &&
        other.isFavourite == this.isFavourite &&
        other.hasPoster == this.hasPoster &&
        other.lastChangedAt == this.lastChangedAt;
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i5.DeepCollectionEquality();
    return _i3.Object.hashAll([
      this.id,
      this.title,
      this.description,
      deepEquals.hash(this.entries),
      deepEquals.hash(this.sharedWith),
      this.isOwner,
      this.isFavourite,
      this.hasPoster,
      this.lastChangedAt,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for Set: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Set: complex types cannot be URI-encoded',
    );
  }
}
