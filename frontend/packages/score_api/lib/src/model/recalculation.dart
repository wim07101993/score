// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i5;
import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/recalculation_state_model.dart' as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// One recalculation of the metadata of every score: where it is, and what it
/// found so far. What it found is written as it goes, so a running one says how
/// far it got.
///
@_i2.immutable
class Recalculation extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const Recalculation({
    required this.id,
    required this.state,
    required this.requestedAt,
    required this.scores,
    required this.changed,
    required this.unreadable,
    this.startedAt,
    this.finishedAt,
    this.total,
    this.error,
  });

  factory Recalculation.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {
        r'id',
        r'state',
        r'requested_at',
        r'started_at',
        r'finished_at',
        r'total',
        r'scores',
        r'changed',
        r'unreadable',
        r'error',
      },
      listKeys: {r'changed', r'unreadable'},
      context: r'Recalculation',
    );
    return Recalculation(
      id: _$values[r'id'].decodeSimpleString(context: r'Recalculation.id'),
      state: _i4.RecalculationStateModel.fromSimple(
        _$values[r'state'],
        explode: explode,
      ),
      requestedAt: _$values[r'requested_at'].decodeSimpleDateTime(
        context: r'Recalculation.requested_at',
      ),
      startedAt: _$values[r'started_at'].decodeSimpleNullableDateTime(
        context: r'Recalculation.started_at',
      ),
      finishedAt: _$values[r'finished_at'].decodeSimpleNullableDateTime(
        context: r'Recalculation.finished_at',
      ),
      total: _$values[r'total'].decodeSimpleNullableInt(
        context: r'Recalculation.total',
      ),
      scores: _$values[r'scores'].decodeSimpleInt(
        context: r'Recalculation.scores',
      ),
      changed: _$values[r'changed'].decodeSimpleStringList(
        context: r'Recalculation.changed',
      ),
      unreadable: _$values[r'unreadable'].decodeSimpleStringList(
        context: r'Recalculation.unreadable',
      ),
      error: _$values[r'error'].decodeSimpleNullableString(
        context: r'Recalculation.error',
      ),
    );
  }

  factory Recalculation.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Recalculation');
    return Recalculation(
      id: _$map[r'id'].decodeJsonString(context: r'Recalculation.id'),
      state: _i4.RecalculationStateModel.fromJson(_$map[r'state']),
      requestedAt: _$map[r'requested_at'].decodeJsonDateTime(
        context: r'Recalculation.requested_at',
      ),
      startedAt: _$map[r'started_at'].decodeJsonNullableDateTime(
        context: r'Recalculation.started_at',
      ),
      finishedAt: _$map[r'finished_at'].decodeJsonNullableDateTime(
        context: r'Recalculation.finished_at',
      ),
      total: _$map[r'total'].decodeJsonNullableInt(
        context: r'Recalculation.total',
      ),
      scores: _$map[r'scores'].decodeJsonInt(context: r'Recalculation.scores'),
      changed: _$map[r'changed'].decodeJsonList<_i3.String>(
        context: r'Recalculation.changed',
      ),
      unreadable: _$map[r'unreadable'].decodeJsonList<_i3.String>(
        context: r'Recalculation.unreadable',
      ),
      error: _$map[r'error'].decodeJsonNullableString(
        context: r'Recalculation.error',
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
      expectedKeys: {
        r'id',
        r'state',
        r'requested_at',
        r'started_at',
        r'finished_at',
        r'total',
        r'scores',
        r'changed',
        r'unreadable',
        r'error',
      },
      listKeys: {r'changed', r'unreadable'},
      context: r'Recalculation',
    );
    return Recalculation(
      id: _$values[r'id'].decodeFormString(context: r'Recalculation.id'),
      state: _i4.RecalculationStateModel.fromForm(
        _$values[r'state'],
        explode: explode,
      ),
      requestedAt: _$values[r'requested_at'].decodeFormDateTime(
        context: r'Recalculation.requested_at',
      ),
      startedAt: _$values[r'started_at'].decodeFormNullableDateTime(
        context: r'Recalculation.started_at',
      ),
      finishedAt: _$values[r'finished_at'].decodeFormNullableDateTime(
        context: r'Recalculation.finished_at',
      ),
      total: _$values[r'total'].decodeFormNullableInt(
        context: r'Recalculation.total',
      ),
      scores: _$values[r'scores'].decodeFormInt(
        context: r'Recalculation.scores',
      ),
      changed: _$values[r'changed'].decodeFormStringList(
        context: r'Recalculation.changed',
      ),
      unreadable: _$values[r'unreadable'].decodeFormStringList(
        context: r'Recalculation.unreadable',
      ),
      error: _$values[r'error'].decodeFormNullableString(
        context: r'Recalculation.error',
      ),
    );
  }

  /// The id it is followed by.
  final _i3.String id;

  /// - `pending`: waiting for the one running to be done.
  /// - `running`: being run.
  /// - `done`: every document there was to read, was read.
  /// - `failed`: the server could not go on; `error` says why.
  /// - `interrupted`: it was running when the server stopped, and the server
  ///   was told not to run it again when it started.
  ///
  final _i4.RecalculationStateModel state;

  final _i3.DateTime requestedAt;

  /// When it started running, or last started again. Not there while it is pending.
  final _i3.DateTime? startedAt;

  /// When it was done, failed or interrupted.
  final _i3.DateTime? finishedAt;

  /// How many documents there were to read when it started. Not there before it did.
  ///
  /// **Example**:
  /// ```json
  /// 120
  /// ```
  final _i3.int? total;

  /// How many documents it has read so far, the unreadable ones included.
  ///
  /// **Example**:
  /// ```json
  /// 57
  /// ```
  final _i3.int scores;

  /// The scores whose listing said something else than their document, and was corrected.
  final _i3.List<_i3.String> changed;

  /// The scores whose document could not be read, or named something the
  /// listing cannot hold. Their listing is as it was.
  ///
  final _i3.List<_i3.String> unreadable;

  /// Why it failed or was interrupted.
  final _i3.String? error;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': id,
    r'state': state.toJson(),
    r'requested_at': requestedAt.toTimeZonedIso8601String(),
    if (startedAt != null) r'started_at': startedAt?.toTimeZonedIso8601String(),
    if (finishedAt != null)
      r'finished_at': finishedAt?.toTimeZonedIso8601String(),
    if (total != null) r'total': total,
    r'scores': scores,
    r'changed': changed,
    r'unreadable': unreadable,
    if (error != null) r'error': error,
  };

  $$RecalculationCopyWith<Recalculation> get copyWith =>
      _RecalculationCopyWith(this);

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i5.DeepCollectionEquality();
    return other is Recalculation &&
        other.id == this.id &&
        other.state == this.state &&
        other.requestedAt == this.requestedAt &&
        other.startedAt == this.startedAt &&
        other.finishedAt == this.finishedAt &&
        other.total == this.total &&
        other.scores == this.scores &&
        _$deepEquals.equals(other.changed, this.changed) &&
        _$deepEquals.equals(other.unreadable, this.unreadable) &&
        other.error == this.error;
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i5.DeepCollectionEquality();
    return _i3.Object.hashAll([
      id,
      state,
      requestedAt,
      startedAt,
      finishedAt,
      total,
      scores,
      deepEquals.hash(changed),
      deepEquals.hash(unreadable),
      error,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'id'] = _i1.PropertyValue.scalar(id);
    _$result[r'state'] = _i1.PropertyValue.scalar(state.toJson());
    _$result[r'requested_at'] = _i1.PropertyValue.scalar(
      requestedAt.toTimeZonedIso8601String(),
    );
    if (startedAt != null) {
      _$result[r'started_at'] = _i1.PropertyValue.scalar(
        startedAt!.toTimeZonedIso8601String(),
      );
    }
    if (finishedAt != null) {
      _$result[r'finished_at'] = _i1.PropertyValue.scalar(
        finishedAt!.toTimeZonedIso8601String(),
      );
    }
    if (total != null) {
      _$result[r'total'] = _i1.PropertyValue.scalar(total!.toString());
    }
    _$result[r'scores'] = _i1.PropertyValue.scalar(scores.toString());
    _$result[r'changed'] = _i1.PropertyValue.array(changed);
    _$result[r'unreadable'] = _i1.PropertyValue.array(unreadable);
    if (error != null) {
      _$result[r'error'] = _i1.PropertyValue.scalar(error!);
    }
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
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
    _i3.String? id,
    _i4.RecalculationStateModel? state,
    _i3.DateTime? requestedAt,
    _i3.DateTime? startedAt,
    _i3.DateTime? finishedAt,
    _i3.int? total,
    _i3.int? scores,
    _i3.List<_i3.String>? changed,
    _i3.List<_i3.String>? unreadable,
    _i3.String? error,
  });
  _i3.String get id;
  _i4.RecalculationStateModel get state;
  _i3.DateTime get requestedAt;
  _i3.DateTime? get startedAt;
  _i3.DateTime? get finishedAt;
  _i3.int? get total;
  _i3.int get scores;
  _i3.List<_i3.String> get changed;
  _i3.List<_i3.String> get unreadable;
  _i3.String? get error;
}

class _RecalculationCopyWith<$Res> implements $$RecalculationCopyWith<$Res> {
  _RecalculationCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final Recalculation _value;

  @_i3.override
  _i3.String get id => _value.id;

  @_i3.override
  _i4.RecalculationStateModel get state => _value.state;

  @_i3.override
  _i3.DateTime get requestedAt => _value.requestedAt;

  @_i3.override
  _i3.DateTime? get startedAt => _value.startedAt;

  @_i3.override
  _i3.DateTime? get finishedAt => _value.finishedAt;

  @_i3.override
  _i3.int? get total => _value.total;

  @_i3.override
  _i3.int get scores => _value.scores;

  @_i3.override
  _i3.List<_i3.String> get changed => _value.changed;

  @_i3.override
  _i3.List<_i3.String> get unreadable => _value.unreadable;

  @_i3.override
  _i3.String? get error => _value.error;

  @_i3.override
  $Res call({
    _i3.Object? id = _sentinel,
    _i3.Object? state = _sentinel,
    _i3.Object? requestedAt = _sentinel,
    _i3.Object? startedAt = _sentinel,
    _i3.Object? finishedAt = _sentinel,
    _i3.Object? total = _sentinel,
    _i3.Object? scores = _sentinel,
    _i3.Object? changed = _sentinel,
    _i3.Object? unreadable = _sentinel,
    _i3.Object? error = _sentinel,
  }) {
    return (Recalculation(
      id: _i3.identical(id, _sentinel) ? this.id : (id as _i3.String),
      state: _i3.identical(state, _sentinel)
          ? this.state
          : (state as _i4.RecalculationStateModel),
      requestedAt: _i3.identical(requestedAt, _sentinel)
          ? this.requestedAt
          : (requestedAt as _i3.DateTime),
      startedAt: _i3.identical(startedAt, _sentinel)
          ? this.startedAt
          : (startedAt as _i3.DateTime?),
      finishedAt: _i3.identical(finishedAt, _sentinel)
          ? this.finishedAt
          : (finishedAt as _i3.DateTime?),
      total: _i3.identical(total, _sentinel) ? this.total : (total as _i3.int?),
      scores: _i3.identical(scores, _sentinel)
          ? this.scores
          : (scores as _i3.int),
      changed: _i3.identical(changed, _sentinel)
          ? this.changed
          : (changed as _i3.List<_i3.String>),
      unreadable: _i3.identical(unreadable, _sentinel)
          ? this.unreadable
          : (unreadable as _i3.List<_i3.String>),
      error: _i3.identical(error, _sentinel)
          ? this.error
          : (error as _i3.String?),
    ) as $Res);
  }
}
