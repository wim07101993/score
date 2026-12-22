// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i4;
import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// What a recalculation of the metadata of every score did.
@_i2.immutable
class Recalculation extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const Recalculation({
    required this.scores,
    required this.changed,
    required this.unreadable,
  });

  factory Recalculation.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'scores', r'changed', r'unreadable'},
      listKeys: {r'changed', r'unreadable'},
      context: r'Recalculation',
    );
    return Recalculation(
      scores: _$values[r'scores'].decodeSimpleInt(
        context: r'Recalculation.scores',
      ),
      changed: _$values[r'changed'].decodeSimpleStringList(
        context: r'Recalculation.changed',
      ),
      unreadable: _$values[r'unreadable'].decodeSimpleStringList(
        context: r'Recalculation.unreadable',
      ),
    );
  }

  factory Recalculation.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Recalculation');
    return Recalculation(
      scores: _$map[r'scores'].decodeJsonInt(context: r'Recalculation.scores'),
      changed: _$map[r'changed'].decodeJsonList<_i3.String>(
        context: r'Recalculation.changed',
      ),
      unreadable: _$map[r'unreadable'].decodeJsonList<_i3.String>(
        context: r'Recalculation.unreadable',
      ),
    );
  }

  factory Recalculation.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'scores', r'changed', r'unreadable'},
      listKeys: {r'changed', r'unreadable'},
      context: r'Recalculation',
    );
    return Recalculation(
      scores: _$values[r'scores'].decodeFormInt(
        context: r'Recalculation.scores',
      ),
      changed: _$values[r'changed'].decodeFormStringList(
        context: r'Recalculation.changed',
      ),
      unreadable: _$values[r'unreadable'].decodeFormStringList(
        context: r'Recalculation.unreadable',
      ),
    );
  }

  /// How many documents were read, the unreadable ones included.
  ///
  /// **Example**:
  /// ```json
  /// 120
  /// ```
  final _i3.int scores;

  /// The scores whose listing said something else than their document, and was corrected.
  final _i3.List<_i3.String> changed;

  /// The scores whose document could not be read, or named something the
  /// listing cannot hold. Their listing is as it was.
  ///
  final _i3.List<_i3.String> unreadable;

  @_i3.override
  _i3.Object? toJson() => {
    r'scores': scores,
    r'changed': changed,
    r'unreadable': unreadable,
  };

  $$RecalculationCopyWith<Recalculation> get copyWith =>
      _RecalculationCopyWith(this);

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i4.DeepCollectionEquality();
    return other is Recalculation &&
        other.scores == this.scores &&
        _$deepEquals.equals(other.changed, this.changed) &&
        _$deepEquals.equals(other.unreadable, this.unreadable);
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i4.DeepCollectionEquality();
    return _i3.Object.hashAll([
      scores,
      deepEquals.hash(changed),
      deepEquals.hash(unreadable),
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'scores'] = _i1.PropertyValue.scalar(scores.toString());
    _$result[r'changed'] = _i1.PropertyValue.array(changed);
    _$result[r'unreadable'] = _i1.PropertyValue.array(unreadable);
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Recalculation: complex types cannot be URI-encoded',
    );
  }
}

abstract class $$RecalculationCopyWith<$Res> {
  factory $$RecalculationCopyWith(Recalculation value) =
      _RecalculationCopyWith<$Res>;

  $Res call({
    _i3.int? scores,
    _i3.List<_i3.String>? changed,
    _i3.List<_i3.String>? unreadable,
  });
  _i3.int get scores;
  _i3.List<_i3.String> get changed;
  _i3.List<_i3.String> get unreadable;
}

class _RecalculationCopyWith<$Res> implements $$RecalculationCopyWith<$Res> {
  _RecalculationCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final Recalculation _value;

  @_i3.override
  _i3.int get scores => _value.scores;

  @_i3.override
  _i3.List<_i3.String> get changed => _value.changed;

  @_i3.override
  _i3.List<_i3.String> get unreadable => _value.unreadable;

  @_i3.override
  $Res call({
    _i3.Object? scores = _sentinel,
    _i3.Object? changed = _sentinel,
    _i3.Object? unreadable = _sentinel,
  }) {
    return (Recalculation(
      scores: _i3.identical(scores, _sentinel)
          ? this.scores
          : (scores as _i3.int),
      changed: _i3.identical(changed, _sentinel)
          ? this.changed
          : (changed as _i3.List<_i3.String>),
      unreadable: _i3.identical(unreadable, _sentinel)
          ? this.unreadable
          : (unreadable as _i3.List<_i3.String>),
    ) as $Res);
  }
}
