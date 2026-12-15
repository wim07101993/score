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
/// shelf: order says nothing, and a score is in it or it is not. Everything else
/// is the same, because it is the same music: it is shared by address, its
/// entries carry the key the group plays a piece in, and every player has their
/// own view of every entry.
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
    required this.isPublic,
    required this.isSharedWithCaller,
    required this.lastChangedAt,
  });

  factory Collection.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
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
      isPublic: _$map[r'is_public'].decodeJsonBool(
        context: r'Collection.is_public',
      ),
      isSharedWithCaller: _$map[r'is_shared_with_caller'].decodeJsonBool(
        context: r'Collection.is_shared_with_caller',
      ),
      lastChangedAt: _$map[r'last_changed_at'].decodeJsonDateTime(
        context: r'Collection.last_changed_at',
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

  /// The addresses the collection is readable by.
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

  /// Whether this collection is the caller's to change. A collection that is
  /// only shared with the caller, or that is public, can be read but not
  /// written or deleted.
  ///
  final _i3.bool isOwner;

  /// Whether every signed-in user can read the collection, rather than only
  /// its owner and the addresses it is shared with.
  ///
  /// Unlike `shared_with` this is told to everybody who can read it: there is
  /// nothing private about the answer, since everybody it applies to can read
  /// the collection anyway.
  ///
  final _i3.bool isPublic;

  /// Whether the caller's own address is one the collection is shared with.
  /// Always false for the owner, who is never on their own list.
  ///
  /// A collection the caller neither owns nor is shared with is one they can
  /// read because it is public. A client tells those apart so that what
  /// somebody keeps and what everybody can find are not one list.
  ///
  final _i3.bool isSharedWithCaller;

  /// When the collection was last written.
  final _i3.DateTime lastChangedAt;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': id,
    r'title': title,
    r'description': description,
    r'entries': entries.map((e) => e.toJson()).toList(),
    r'shared_with': sharedWith,
    r'is_owner': isOwner,
    r'is_public': isPublic,
    r'is_shared_with_caller': isSharedWithCaller,
    r'last_changed_at': lastChangedAt.toTimeZonedIso8601String(),
  };

  $$CollectionCopyWith<Collection> get copyWith => _CollectionCopyWith(this);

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
        other.isPublic == this.isPublic &&
        other.isSharedWithCaller == this.isSharedWithCaller &&
        other.lastChangedAt == this.lastChangedAt;
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i5.DeepCollectionEquality();
    return _i3.Object.hashAll([
      id,
      title,
      description,
      deepEquals.hash(entries),
      deepEquals.hash(sharedWith),
      isOwner,
      isPublic,
      isSharedWithCaller,
      lastChangedAt,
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

abstract class $$CollectionCopyWith<$Res> {
  factory $$CollectionCopyWith(Collection value) = _CollectionCopyWith<$Res>;

  $Res call({
    _i3.String? id,
    _i3.String? title,
    _i3.String? description,
    _i3.List<_i4.CollectionEntry>? entries,
    _i3.List<_i3.String>? sharedWith,
    _i3.bool? isOwner,
    _i3.bool? isPublic,
    _i3.bool? isSharedWithCaller,
    _i3.DateTime? lastChangedAt,
  });
  _i3.String get id;
  _i3.String get title;
  _i3.String get description;
  _i3.List<_i4.CollectionEntry> get entries;
  _i3.List<_i3.String> get sharedWith;
  _i3.bool get isOwner;
  _i3.bool get isPublic;
  _i3.bool get isSharedWithCaller;
  _i3.DateTime get lastChangedAt;
}

class _CollectionCopyWith<$Res> implements $$CollectionCopyWith<$Res> {
  _CollectionCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final Collection _value;

  @_i3.override
  _i3.String get id => _value.id;

  @_i3.override
  _i3.String get title => _value.title;

  @_i3.override
  _i3.String get description => _value.description;

  @_i3.override
  _i3.List<_i4.CollectionEntry> get entries => _value.entries;

  @_i3.override
  _i3.List<_i3.String> get sharedWith => _value.sharedWith;

  @_i3.override
  _i3.bool get isOwner => _value.isOwner;

  @_i3.override
  _i3.bool get isPublic => _value.isPublic;

  @_i3.override
  _i3.bool get isSharedWithCaller => _value.isSharedWithCaller;

  @_i3.override
  _i3.DateTime get lastChangedAt => _value.lastChangedAt;

  @_i3.override
  $Res call({
    _i3.Object? id = _sentinel,
    _i3.Object? title = _sentinel,
    _i3.Object? description = _sentinel,
    _i3.Object? entries = _sentinel,
    _i3.Object? sharedWith = _sentinel,
    _i3.Object? isOwner = _sentinel,
    _i3.Object? isPublic = _sentinel,
    _i3.Object? isSharedWithCaller = _sentinel,
    _i3.Object? lastChangedAt = _sentinel,
  }) {
    return (Collection(
      id: _i3.identical(id, _sentinel) ? this.id : (id as _i3.String),
      title: _i3.identical(title, _sentinel)
          ? this.title
          : (title as _i3.String),
      description: _i3.identical(description, _sentinel)
          ? this.description
          : (description as _i3.String),
      entries: _i3.identical(entries, _sentinel)
          ? this.entries
          : (entries as _i3.List<_i4.CollectionEntry>),
      sharedWith: _i3.identical(sharedWith, _sentinel)
          ? this.sharedWith
          : (sharedWith as _i3.List<_i3.String>),
      isOwner: _i3.identical(isOwner, _sentinel)
          ? this.isOwner
          : (isOwner as _i3.bool),
      isPublic: _i3.identical(isPublic, _sentinel)
          ? this.isPublic
          : (isPublic as _i3.bool),
      isSharedWithCaller: _i3.identical(isSharedWithCaller, _sentinel)
          ? this.isSharedWithCaller
          : (isSharedWithCaller as _i3.bool),
      lastChangedAt: _i3.identical(lastChangedAt, _sentinel)
          ? this.lastChangedAt
          : (lastChangedAt as _i3.DateTime),
    ) as $Res);
  }
}
