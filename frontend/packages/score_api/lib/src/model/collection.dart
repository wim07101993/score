// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i5;
import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/collection_entry.dart' as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// A group of scores that belong together without being played in any particular
/// order: the pieces a book holds, the repertoire a band can be asked for.
///
/// It is the other half of what a set is. A set is a gig — the same song may come
/// round twice in it, and the order is what is played — while a collection is a
/// shelf: order says nothing, and a score is in it or it is not. And a gig is the
/// business of the band that plays it, while a shelf is there for everybody: any
/// score viewer can read any collection, and its owner and the people it is
/// shared with can change it. Everything else is the same, because it is the same
/// music: its entries carry the key the group plays a piece in, and every player
/// has their own view of every entry.
///
/// A collection says how a score is played, never what it is. Nothing in it
/// changes a score, and a score can be in as many collections as it belongs to
/// without any of them changing it.
///
@_i2.immutable
class Collection extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const Collection({
    required this.id,
    required this.title,
    required this.description,
    required this.entries,
    required this.sharedWith,
    required this.isOwner,
    required this.canEdit,
    required this.isFavourite,
    required this.lastChangedAt,
    required this.hasCover,
  });

  factory Collection.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for Collection: contains complex types',
    );
  }

  factory Collection.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Collection');
    return Collection(
      id: _$map[r'id'].decodeJsonString(context: r'Collection.id'),
      title: _$map[r'title'].decodeJsonString(context: r'Collection.title'),
      description: _$map[r'description'].decodeJsonString(
        context: r'Collection.description',
      ),
      entries: _$map[r'entries']
          .decodeJsonList<_i3.Object?>(context: r'Collection.entries')
          .map(_i4.CollectionEntry.fromJson)
          .toList(),
      sharedWith: _$map[r'shared_with'].decodeJsonList<_i3.String>(
        context: r'Collection.shared_with',
      ),
      isOwner: _$map[r'is_owner'].decodeJsonBool(
        context: r'Collection.is_owner',
      ),
      canEdit: _$map[r'can_edit'].decodeJsonBool(
        context: r'Collection.can_edit',
      ),
      isFavourite: _$map[r'is_favourite'].decodeJsonBool(
        context: r'Collection.is_favourite',
      ),
      lastChangedAt: _$map[r'last_changed_at'].decodeJsonDateTime(
        context: r'Collection.last_changed_at',
      ),
      hasCover: _$map[r'has_cover'].decodeJsonBool(
        context: r'Collection.has_cover',
      ),
    );
  }

  factory Collection.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for Collection: contains complex types',
    );
  }

  /// The id the collection was stored under.
  final _i3.String id;

  /// **Example**:
  /// ```
  /// The Real Book
  /// ```
  ///
  /// **Example**:
  /// ```
  /// vol. 1
  /// ```
  final _i3.String title;

  /// Whatever is worth remembering about the collection as a whole.
  final _i3.String description;

  /// The pieces in the collection, by title.
  ///
  /// A collection has no order of its own, so this is not one: it is the order
  /// a list somebody is looking through should be in. Nothing about a
  /// collection changes when two of them swap places.
  ///
  final _i3.List<_i4.CollectionEntry> entries;

  /// The addresses of the people who may change the collection besides its owner.
  ///
  /// Only filled in for the owner; for everyone else it is empty. Everybody can
  /// read the collection, and whose addresses are on it is not everybody's business:
  /// `can_edit` says whether the caller may change it.
  ///
  ///
  /// **Example**:
  /// ```json
  /// [
  ///   "bas@example.com"
  /// ]
  /// ```
  final _i3.List<_i3.String> sharedWith;

  /// Whether this collection is the caller's: theirs to delete, and to say who may
  /// change it.
  ///
  final _i3.bool isOwner;

  /// Whether the caller may change this collection: it is theirs, or it is shared
  /// with them. Everybody else can read it.
  ///
  final _i3.bool canEdit;

  /// Whether the collection is one of the caller's favourites. It is the caller's
  /// alone: somebody else reading the same collection is told about their own.
  ///
  final _i3.bool isFavourite;

  /// When the collection was last written.
  final _i3.DateTime lastChangedAt;

  /// Whether the collection has cover art. That is all a collection says about
  /// it: the image, what kind it is and which one it is, are at
  /// `/collections/{collectionId}/cover`.
  ///
  final _i3.bool hasCover;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'title': this.title,
    r'description': this.description,
    r'entries': this.entries.map((e) => e.toJson()).toList(),
    r'shared_with': this.sharedWith,
    r'is_owner': this.isOwner,
    r'can_edit': this.canEdit,
    r'is_favourite': this.isFavourite,
    r'last_changed_at': this.lastChangedAt.toTimeZonedIso8601String(),
    r'has_cover': this.hasCover,
  };

  Collection Function({
    _i3.String? id,
    _i3.String? title,
    _i3.String? description,
    _i3.List<_i4.CollectionEntry>? entries,
    _i3.List<_i3.String>? sharedWith,
    _i3.bool? isOwner,
    _i3.bool? canEdit,
    _i3.bool? isFavourite,
    _i3.DateTime? lastChangedAt,
    _i3.bool? hasCover,
  })
  get copyWith {
    return ({
      _i3.String? id,
      _i3.String? title,
      _i3.String? description,
      _i3.List<_i4.CollectionEntry>? entries,
      _i3.List<_i3.String>? sharedWith,
      _i3.bool? isOwner,
      _i3.bool? canEdit,
      _i3.bool? isFavourite,
      _i3.DateTime? lastChangedAt,
      _i3.bool? hasCover,
    }) => Collection(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      entries: entries ?? this.entries,
      sharedWith: sharedWith ?? this.sharedWith,
      isOwner: isOwner ?? this.isOwner,
      canEdit: canEdit ?? this.canEdit,
      isFavourite: isFavourite ?? this.isFavourite,
      lastChangedAt: lastChangedAt ?? this.lastChangedAt,
      hasCover: hasCover ?? this.hasCover,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i5.DeepCollectionEquality();
    return other is Collection &&
        other.id == this.id &&
        other.title == this.title &&
        other.description == this.description &&
        _$deepEquals.equals(other.entries, this.entries) &&
        _$deepEquals.equals(other.sharedWith, this.sharedWith) &&
        other.isOwner == this.isOwner &&
        other.canEdit == this.canEdit &&
        other.isFavourite == this.isFavourite &&
        other.lastChangedAt == this.lastChangedAt &&
        other.hasCover == this.hasCover;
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
      this.canEdit,
      this.isFavourite,
      this.lastChangedAt,
      this.hasCover,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for Collection: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Collection: complex types cannot be URI-encoded',
    );
  }
}
