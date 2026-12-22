// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i4;
import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// What became of the scores in a set or a collection that was deleted with its
/// scores. Every score that was in it is in one of the two lists.
///
/// It is the same answer for a set as for a collection: either way it is the
/// library the scores were deleted from, and either way a score is kept for
/// being somewhere else.
///
@_i2.immutable
class DeletedScores extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const DeletedScores({required this.deleted, required this.kept});

  factory DeletedScores.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'deleted', r'kept'},
      listKeys: {r'deleted', r'kept'},
      context: r'DeletedScores',
    );
    return DeletedScores(
      deleted: _$values[r'deleted'].decodeSimpleStringList(
        context: r'DeletedScores.deleted',
      ),
      kept: _$values[r'kept'].decodeSimpleStringList(
        context: r'DeletedScores.kept',
      ),
    );
  }

  factory DeletedScores.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'DeletedScores');
    return DeletedScores(
      deleted: _$map[r'deleted'].decodeJsonList<_i3.String>(
        context: r'DeletedScores.deleted',
      ),
      kept: _$map[r'kept'].decodeJsonList<_i3.String>(
        context: r'DeletedScores.kept',
      ),
    );
  }

  factory DeletedScores.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'deleted', r'kept'},
      listKeys: {r'deleted', r'kept'},
      context: r'DeletedScores',
    );
    return DeletedScores(
      deleted: _$values[r'deleted'].decodeFormStringList(
        context: r'DeletedScores.deleted',
      ),
      kept: _$values[r'kept'].decodeFormStringList(
        context: r'DeletedScores.kept',
      ),
    );
  }

  /// The scores that were deleted. They turn up in the change window of the
  /// scores as deleted, as any deleted score does.
  ///
  final _i3.List<_i3.String> deleted;

  /// The scores that were not deleted, because they are also in another set
  /// or collection, whoever's that is. Nothing is taken out of those behind
  /// their owner's back; deleting one of these scores on its own says where it
  /// is.
  ///
  final _i3.List<_i3.String> kept;

  @_i3.override
  _i3.Object? toJson() => {r'deleted': deleted, r'kept': kept};

  $$DeletedScoresCopyWith<DeletedScores> get copyWith =>
      _DeletedScoresCopyWith(this);

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i4.DeepCollectionEquality();
    return other is DeletedScores &&
        _$deepEquals.equals(other.deleted, this.deleted) &&
        _$deepEquals.equals(other.kept, this.kept);
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i4.DeepCollectionEquality();
    return _i3.Object.hashAll([
      deepEquals.hash(deleted),
      deepEquals.hash(kept),
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'deleted'] = _i1.PropertyValue.array(deleted);
    _$result[r'kept'] = _i1.PropertyValue.array(kept);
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
      r'Cannot uriEncode DeletedScores: complex types cannot be URI-encoded',
    );
  }
}

abstract class $$DeletedScoresCopyWith<$Res> {
  factory $$DeletedScoresCopyWith(DeletedScores value) =
      _DeletedScoresCopyWith<$Res>;

  $Res call({_i3.List<_i3.String>? deleted, _i3.List<_i3.String>? kept});
  _i3.List<_i3.String> get deleted;
  _i3.List<_i3.String> get kept;
}

class _DeletedScoresCopyWith<$Res> implements $$DeletedScoresCopyWith<$Res> {
  _DeletedScoresCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final DeletedScores _value;

  @_i3.override
  _i3.List<_i3.String> get deleted => _value.deleted;

  @_i3.override
  _i3.List<_i3.String> get kept => _value.kept;

  @_i3.override
  $Res call({_i3.Object? deleted = _sentinel, _i3.Object? kept = _sentinel}) {
    return (DeletedScores(
      deleted: _i3.identical(deleted, _sentinel)
          ? this.deleted
          : (deleted as _i3.List<_i3.String>),
      kept: _i3.identical(kept, _sentinel)
          ? this.kept
          : (kept as _i3.List<_i3.String>),
    ) as $Res);
  }
}
