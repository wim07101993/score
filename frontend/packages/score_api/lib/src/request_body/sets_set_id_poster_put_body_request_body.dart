// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i2;

@_i1.immutable
sealed class SetsSetIdPosterPutBodyRequestBody {
  const SetsSetIdPosterPutBodyRequestBody();
}

@_i1.immutable
class SetsSetIdPosterPutBodyRequestBodyJpeg
    extends SetsSetIdPosterPutBodyRequestBody {
  const SetsSetIdPosterPutBodyRequestBodyJpeg(this.value);

  final _i2.TonikFile value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is SetsSetIdPosterPutBodyRequestBodyJpeg &&
        other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}

@_i1.immutable
class SetsSetIdPosterPutBodyRequestBodyPng
    extends SetsSetIdPosterPutBodyRequestBody {
  const SetsSetIdPosterPutBodyRequestBodyPng(this.value);

  final _i2.TonikFile value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is SetsSetIdPosterPutBodyRequestBodyPng &&
        other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}

@_i1.immutable
class SetsSetIdPosterPutBodyRequestBodyWebp
    extends SetsSetIdPosterPutBodyRequestBody {
  const SetsSetIdPosterPutBodyRequestBodyWebp(this.value);

  final _i2.TonikFile value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is SetsSetIdPosterPutBodyRequestBodyWebp &&
        other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}
