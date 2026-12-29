// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i5;
import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/stroke.dart' as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// What one player has pencilled on the music of one entry of a set: a breath, a
/// fingering, a circle around a sharp.
///
/// It belongs to the player the way their `view` does. Everyone who can read the
/// set has their own, and nobody is told anything about anybody else's.
///
@_i2.immutable
class SetEntryAnnotations extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const SetEntryAnnotations({required this.strokes});

  factory SetEntryAnnotations.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for SetEntryAnnotations: contains complex types',
    );
  }

  factory SetEntryAnnotations.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'SetEntryAnnotations');
    return SetEntryAnnotations(
      strokes: _$map[r'strokes']
          .decodeJsonList<_i3.Object?>(context: r'SetEntryAnnotations.strokes')
          .map(_i4.Stroke.fromJson)
          .toList(),
    );
  }

  factory SetEntryAnnotations.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for SetEntryAnnotations: contains complex types',
    );
  }

  /// The lines of the pencil, in the order they were drawn.
  final _i3.List<_i4.Stroke> strokes;

  @_i3.override
  _i3.Object? toJson() => {
    r'strokes': this.strokes.map((e) => e.toJson()).toList(),
  };

  SetEntryAnnotations Function({_i3.List<_i4.Stroke>? strokes}) get copyWith {
    return ({_i3.List<_i4.Stroke>? strokes}) =>
        SetEntryAnnotations(strokes: strokes ?? this.strokes);
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i5.DeepCollectionEquality();
    return other is SetEntryAnnotations &&
        _$deepEquals.equals(other.strokes, this.strokes);
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i5.DeepCollectionEquality();
    return deepEquals.hash(this.strokes);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for SetEntryAnnotations: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode SetEntryAnnotations: complex types cannot be URI-encoded',
    );
  }
}
