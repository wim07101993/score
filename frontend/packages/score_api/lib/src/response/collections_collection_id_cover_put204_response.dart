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
  _i2.int get hashCode => this.eTag.hashCode;

  CollectionsCollectionIdCoverPut204Response Function({_i2.String? eTag})
  get copyWith {
    return ({_i2.String? eTag}) =>
        CollectionsCollectionIdCoverPut204Response(eTag: eTag ?? this.eTag);
  }
}
