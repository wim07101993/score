// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i2;

@_i1.immutable
sealed class CollectionsCollectionIdCoverPutBodyRequestBody {
  const CollectionsCollectionIdCoverPutBodyRequestBody();
}

@_i1.immutable
class CollectionsCollectionIdCoverPutBodyRequestBodyPng
    extends CollectionsCollectionIdCoverPutBodyRequestBody {
  const CollectionsCollectionIdCoverPutBodyRequestBodyPng(this.value);

  final _i2.TonikFile value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CollectionsCollectionIdCoverPutBodyRequestBodyPng &&
        other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}

@_i1.immutable
class CollectionsCollectionIdCoverPutBodyRequestBodyJpeg
    extends CollectionsCollectionIdCoverPutBodyRequestBody {
  const CollectionsCollectionIdCoverPutBodyRequestBodyJpeg(this.value);

  final _i2.TonikFile value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CollectionsCollectionIdCoverPutBodyRequestBodyJpeg &&
        other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}
