// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;

@_i1.immutable
class SetsSetIdPosterGet304Response {
  const SetsSetIdPosterGet304Response({required this.eTag});

  final _i2.String eTag;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is SetsSetIdPosterGet304Response && other.eTag == this.eTag;
  }

  @_i2.override
  _i2.int get hashCode => eTag.hashCode;

  $$SetsSetIdPosterGet304ResponseCopyWith<SetsSetIdPosterGet304Response>
  get copyWith => _SetsSetIdPosterGet304ResponseCopyWith(this);
}

abstract class $$SetsSetIdPosterGet304ResponseCopyWith<$Res> {
  factory $$SetsSetIdPosterGet304ResponseCopyWith(
    SetsSetIdPosterGet304Response value,
  ) = _SetsSetIdPosterGet304ResponseCopyWith<$Res>;

  $Res call({_i2.String? eTag});
  _i2.String get eTag;
}

class _SetsSetIdPosterGet304ResponseCopyWith<$Res>
    implements $$SetsSetIdPosterGet304ResponseCopyWith<$Res> {
  _SetsSetIdPosterGet304ResponseCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final SetsSetIdPosterGet304Response _value;

  @_i2.override
  _i2.String get eTag => _value.eTag;

  @_i2.override
  $Res call({_i2.Object? eTag = _sentinel}) {
    return (SetsSetIdPosterGet304Response(
      eTag: _i2.identical(eTag, _sentinel) ? this.eTag : (eTag as _i2.String),
    ) as $Res);
  }
}
