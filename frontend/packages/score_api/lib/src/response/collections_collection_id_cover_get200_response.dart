// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i2;

@_i1.immutable
sealed class CollectionsCollectionIdCoverGet200Response {
  const CollectionsCollectionIdCoverGet200Response();
}

@_i1.immutable
class CollectionsCollectionIdCoverGet200ResponsePng
    extends CollectionsCollectionIdCoverGet200Response {
  const CollectionsCollectionIdCoverGet200ResponsePng({required this.body});

  final _i2.TonikFile body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CollectionsCollectionIdCoverGet200ResponsePng &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}

@_i1.immutable
class CollectionsCollectionIdCoverGet200ResponseJpeg
    extends CollectionsCollectionIdCoverGet200Response {
  const CollectionsCollectionIdCoverGet200ResponseJpeg({required this.body});

  final _i2.TonikFile body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CollectionsCollectionIdCoverGet200ResponseJpeg &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}
