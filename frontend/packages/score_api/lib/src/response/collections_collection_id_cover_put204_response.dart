// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;

@_i1.immutable
class CollectionsCollectionIdCoverPut204Response {
  const CollectionsCollectionIdCoverPut204Response({required this.eTag});

  final _i2.String eTag;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is CollectionsCollectionIdCoverPut204Response &&
        other.eTag == this.eTag;
  }

  @_i2.override
  _i2.int get hashCode => eTag.hashCode;

  $$CollectionsCollectionIdCoverPut204ResponseCopyWith<
    CollectionsCollectionIdCoverPut204Response
  >
  get copyWith => _CollectionsCollectionIdCoverPut204ResponseCopyWith(this);
}

abstract class $$CollectionsCollectionIdCoverPut204ResponseCopyWith<$Res> {
  factory $$CollectionsCollectionIdCoverPut204ResponseCopyWith(
    CollectionsCollectionIdCoverPut204Response value,
  ) = _CollectionsCollectionIdCoverPut204ResponseCopyWith<$Res>;

  $Res call({_i2.String? eTag});
  _i2.String get eTag;
}

class _CollectionsCollectionIdCoverPut204ResponseCopyWith<$Res>
    implements $$CollectionsCollectionIdCoverPut204ResponseCopyWith<$Res> {
  _CollectionsCollectionIdCoverPut204ResponseCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final CollectionsCollectionIdCoverPut204Response _value;

  @_i2.override
  _i2.String get eTag => _value.eTag;

  @_i2.override
  $Res call({_i2.Object? eTag = _sentinel}) {
    return (CollectionsCollectionIdCoverPut204Response(
      eTag: _i2.identical(eTag, _sentinel) ? this.eTag : (eTag as _i2.String),
    ) as $Res);
  }
}
