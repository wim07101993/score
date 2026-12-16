// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;

@_i1.immutable
class SetsSetIdPosterPut204Response {
  const SetsSetIdPosterPut204Response({required this.eTag});

  final _i2.String eTag;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is SetsSetIdPosterPut204Response && other.eTag == this.eTag;
  }

  @_i2.override
  _i2.int get hashCode => eTag.hashCode;

  $$SetsSetIdPosterPut204ResponseCopyWith<SetsSetIdPosterPut204Response>
  get copyWith => _SetsSetIdPosterPut204ResponseCopyWith(this);
}

abstract class $$SetsSetIdPosterPut204ResponseCopyWith<$Res> {
  factory $$SetsSetIdPosterPut204ResponseCopyWith(
    SetsSetIdPosterPut204Response value,
  ) = _SetsSetIdPosterPut204ResponseCopyWith<$Res>;

  $Res call({_i2.String? eTag});
  _i2.String get eTag;
}

class _SetsSetIdPosterPut204ResponseCopyWith<$Res>
    implements $$SetsSetIdPosterPut204ResponseCopyWith<$Res> {
  _SetsSetIdPosterPut204ResponseCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final SetsSetIdPosterPut204Response _value;

  @_i2.override
  _i2.String get eTag => _value.eTag;

  @_i2.override
  $Res call({_i2.Object? eTag = _sentinel}) {
    return (SetsSetIdPosterPut204Response(
      eTag: _i2.identical(eTag, _sentinel) ? this.eTag : (eTag as _i2.String),
    ) as $Res);
  }
}
