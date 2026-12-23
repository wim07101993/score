// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// A collection as the client states it: what the group of pieces is. Who may read
/// it is not something to state: every score viewer can.
///
/// What is in it is not here. An entry is a resource of its own, written and
/// taken out one at a time at
/// `/collections/{collectionId}/entries/{entryId}`, so a collection is created
/// empty and filled afterwards. That is what keeps the whole of a book from being
/// restated every time a title is corrected, and what lets a client that added
/// one piece send one piece.
///
@_i2.immutable
class WriteCollection extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const WriteCollection({required this.title, required this.description});

  factory WriteCollection.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'title', r'description'},
      listKeys: {},
      context: r'WriteCollection',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return WriteCollection(
      title: _$values[r'title'].decodeSimpleString(
        context: r'WriteCollection.title',
      ),
      description: _$values[r'description'].decodeSimpleString(
        context: r'WriteCollection.description',
      ),
    );
  }

  factory WriteCollection.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'WriteCollection');
    return WriteCollection(
      title: _$map[r'title'].decodeJsonString(
        context: r'WriteCollection.title',
      ),
      description: _$map[r'description'].decodeJsonString(
        context: r'WriteCollection.description',
      ),
    );
  }

  factory WriteCollection.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'title', r'description'},
      listKeys: {},
      context: r'WriteCollection',
    );
    return WriteCollection(
      title: _$values[r'title'].decodeFormString(
        context: r'WriteCollection.title',
      ),
      description: _$values[r'description'].decodeFormString(
        context: r'WriteCollection.description',
      ),
    );
  }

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

  final _i3.String description;

  @_i3.override
  _i3.Object? toJson() => {
    r'title': this.title,
    r'description': this.description,
  };

  WriteCollection Function({_i3.String? title, _i3.String? description})
  get copyWith {
    return ({_i3.String? title, _i3.String? description}) => WriteCollection(
      title: title ?? this.title,
      description: description ?? this.description,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is WriteCollection &&
        other.title == this.title &&
        other.description == this.description;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.title, this.description]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'title'] = _i1.PropertyValue.scalar(this.title);
    _$result[r'description'] = _i1.PropertyValue.scalar(this.description);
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
      r'Cannot uriEncode WriteCollection: complex types cannot be URI-encoded',
    );
  }
}
