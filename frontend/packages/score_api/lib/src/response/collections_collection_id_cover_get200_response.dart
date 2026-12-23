// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i3;

@_i1.immutable
sealed class CollectionsCollectionIdCoverGet200Response {
  const CollectionsCollectionIdCoverGet200Response({required this.eTag});

  final _i2.String eTag;
}

@_i1.immutable
class CollectionsCollectionIdCoverGet200ResponsePng
    extends CollectionsCollectionIdCoverGet200Response {
  const CollectionsCollectionIdCoverGet200ResponsePng({
    required super.eTag,
    required this.body,
  });

  final _i3.TonikFile body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is CollectionsCollectionIdCoverGet200ResponsePng &&
        other.eTag == this.eTag &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode {
    return _i2.Object.hashAll([this.eTag, this.body]);
  }

  CollectionsCollectionIdCoverGet200ResponsePng Function({
    _i2.String? eTag,
    _i3.TonikFile? body,
  })
  get copyWith {
    return ({_i2.String? eTag, _i3.TonikFile? body}) =>
        CollectionsCollectionIdCoverGet200ResponsePng(
          eTag: eTag ?? this.eTag,
          body: body ?? this.body,
        );
  }
}

@_i1.immutable
class CollectionsCollectionIdCoverGet200ResponseJpeg
    extends CollectionsCollectionIdCoverGet200Response {
  const CollectionsCollectionIdCoverGet200ResponseJpeg({
    required super.eTag,
    required this.body,
  });

  final _i3.TonikFile body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is CollectionsCollectionIdCoverGet200ResponseJpeg &&
        other.eTag == this.eTag &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode {
    return _i2.Object.hashAll([this.eTag, this.body]);
  }

  CollectionsCollectionIdCoverGet200ResponseJpeg Function({
    _i2.String? eTag,
    _i3.TonikFile? body,
  })
  get copyWith {
    return ({_i2.String? eTag, _i3.TonikFile? body}) =>
        CollectionsCollectionIdCoverGet200ResponseJpeg(
          eTag: eTag ?? this.eTag,
          body: body ?? this.body,
        );
  }
}
