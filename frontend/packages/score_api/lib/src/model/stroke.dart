// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i4;
import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// One line of the pencil, from where it was put down to where it was lifted.
///
/// Music is laid out anew for every screen, zoom and choice of parts, so a
/// stroke has no place on a page. It is held to a place in the music instead: a
/// staff, a measure and a moment in that measure. Its points are measured from
/// there, in staff spaces — the distance between two lines of a staff — so that
/// it moves and grows with the notes it was drawn on.
///
@_i2.immutable
class Stroke extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Stroke({
    required this.partId,
    required this.staff,
    required this.measure,
    required this.position,
    required this.points,
    this.color,
  });

  factory Stroke.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for Stroke: contains complex types',
    );
  }

  factory Stroke.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Stroke');
    return Stroke(
      partId: _$map[r'part_id'].decodeJsonString(context: r'Stroke.part_id'),
      staff: _$map[r'staff'].decodeJsonInt(context: r'Stroke.staff'),
      measure: _$map[r'measure'].decodeJsonInt(context: r'Stroke.measure'),
      position: _$map[r'position'].decodeJsonString(
        context: r'Stroke.position',
      ),
      color: _$map[r'color'].decodeJsonNullableString(context: r'Stroke.color'),
      points: _$map[r'points']
          .decodeJsonList<_i3.Object?>(context: r'Stroke.points')
          .map((e) => e.decodeJsonList<_i3.double>(context: r'Stroke.points'))
          .toList(),
    );
  }

  factory Stroke.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for Stroke: contains complex types',
    );
  }

  /// The part whose staff it is drawn on, by its MusicXML part id. A stroke is
  /// off screen whenever its part is.
  ///
  ///
  /// **Example**:
  /// ```
  /// P1
  /// ```
  final _i3.String partId;

  /// Which staff of the part, counting from one at the top.
  ///
  /// **Example**:
  /// ```json
  /// 1
  /// ```
  final _i3.int staff;

  /// Which measure of the score, counting from zero. It is not the number that
  /// is printed, which a score can skip or repeat.
  ///
  ///
  /// **Example**:
  /// ```json
  /// 12
  /// ```
  final _i3.int measure;

  /// The moment in the measure, as a fraction of a whole note. A fraction
  /// rather than a decimal, as a triplet falls on no decimal exactly.
  ///
  ///
  /// **Example**:
  /// ```
  /// 3/8
  /// ```
  final _i3.String position;

  /// The colour of the pencil on white paper. Left out for the plain pencil,
  /// which has the colour of the notes on whatever page they are shown on.
  ///
  ///
  /// **Example**:
  /// ```
  /// #d32f2f
  /// ```
  final _i3.String? color;

  /// Where the pencil went, each as how far right of the moment and how far
  /// below the top line of the staff it is, in staff spaces. A single one is a
  /// dot.
  ///
  ///
  /// **Example**:
  /// ```json
  /// [
  ///   [
  ///     -0.8,
  ///     -1.2
  ///   ],
  ///   [
  ///     0,
  ///     -1.9
  ///   ],
  ///   [
  ///     0.8,
  ///     -1.2
  ///   ]
  /// ]
  /// ```
  final _i3.List<_i3.List<_i3.double>> points;

  @_i3.override
  _i3.Object? toJson() => {
    r'part_id': this.partId,
    r'staff': this.staff,
    r'measure': this.measure,
    r'position': this.position,
    if (this.color != null) r'color': this.color,
    r'points': this.points,
  };

  Stroke Function({
    _i3.String? partId,
    _i3.int? staff,
    _i3.int? measure,
    _i3.String? position,
    _i3.String? color,
    _i3.List<_i3.List<_i3.double>>? points,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.String? partId,
      _i3.int? staff,
      _i3.int? measure,
      _i3.String? position,
      _i3.Object? color = _sentinel,
      _i3.List<_i3.List<_i3.double>>? points,
    }) => Stroke(
      partId: partId ?? this.partId,
      staff: staff ?? this.staff,
      measure: measure ?? this.measure,
      position: position ?? this.position,
      color: _i3.identical(color, _sentinel)
          ? this.color
          : (color as _i3.String?),
      points: points ?? this.points,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i4.DeepCollectionEquality();
    return other is Stroke &&
        other.partId == this.partId &&
        other.staff == this.staff &&
        other.measure == this.measure &&
        other.position == this.position &&
        other.color == this.color &&
        _$deepEquals.equals(other.points, this.points);
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i4.DeepCollectionEquality();
    return _i3.Object.hashAll([
      this.partId,
      this.staff,
      this.measure,
      this.position,
      this.color,
      deepEquals.hash(this.points),
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for Stroke: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Stroke: complex types cannot be URI-encoded',
    );
  }
}
