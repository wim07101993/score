// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;

@_i1.immutable
class CollectionsCollectionIdCoverGet304Response {
  const CollectionsCollectionIdCoverGet304Response({required this.eTag});

  final _i2.String eTag;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is CollectionsCollectionIdCoverGet304Response &&
        other.eTag == this.eTag;
  }

  @_i2.override
  _i2.int get hashCode => eTag.hashCode;

  $$CollectionsCollectionIdCoverGet304ResponseCopyWith<
    CollectionsCollectionIdCoverGet304Response
  >
  get copyWith => _CollectionsCollectionIdCoverGet304ResponseCopyWith(this);
}

abstract class $$CollectionsCollectionIdCoverGet304ResponseCopyWith<$Res> {
  factory $$CollectionsCollectionIdCoverGet304ResponseCopyWith(
    CollectionsCollectionIdCoverGet304Response value,
  ) = _CollectionsCollectionIdCoverGet304ResponseCopyWith<$Res>;

  $Res call({_i2.String? eTag});
  _i2.String get eTag;
}

class _CollectionsCollectionIdCoverGet304ResponseCopyWith<$Res>
    implements $$CollectionsCollectionIdCoverGet304ResponseCopyWith<$Res> {
  _CollectionsCollectionIdCoverGet304ResponseCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final CollectionsCollectionIdCoverGet304Response _value;

  @_i2.override
  _i2.String get eTag => _value.eTag;

  @_i2.override
  $Res call({_i2.Object? eTag = _sentinel}) {
    return (CollectionsCollectionIdCoverGet304Response(
      eTag: _i2.identical(eTag, _sentinel) ? this.eTag : (eTag as _i2.String),
    ) as $Res);
  }
}
