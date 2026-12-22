// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i3;

@_i1.immutable
sealed class SetsSetIdPosterGet200Response {
  const SetsSetIdPosterGet200Response({required this.eTag});

  final _i2.String eTag;
}

@_i1.immutable
class SetsSetIdPosterGet200ResponseJpeg extends SetsSetIdPosterGet200Response {
  const SetsSetIdPosterGet200ResponseJpeg({
    required super.eTag,
    required this.body,
  });

  final _i3.TonikFile body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is SetsSetIdPosterGet200ResponseJpeg &&
        other.eTag == this.eTag &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode {
    return _i2.Object.hashAll([this.eTag, this.body]);
  }

  SetsSetIdPosterGet200ResponseJpeg Function({
    _i2.String? eTag,
    _i3.TonikFile? body,
  })
  get copyWith {
    return ({_i2.String? eTag, _i3.TonikFile? body}) =>
        SetsSetIdPosterGet200ResponseJpeg(
          eTag: eTag ?? this.eTag,
          body: body ?? this.body,
        );
  }
}

@_i1.immutable
class SetsSetIdPosterGet200ResponsePng extends SetsSetIdPosterGet200Response {
  const SetsSetIdPosterGet200ResponsePng({
    required super.eTag,
    required this.body,
  });

  final _i3.TonikFile body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is SetsSetIdPosterGet200ResponsePng &&
        other.eTag == this.eTag &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode {
    return _i2.Object.hashAll([this.eTag, this.body]);
  }

  SetsSetIdPosterGet200ResponsePng Function({
    _i2.String? eTag,
    _i3.TonikFile? body,
  })
  get copyWith {
    return ({_i2.String? eTag, _i3.TonikFile? body}) =>
        SetsSetIdPosterGet200ResponsePng(
          eTag: eTag ?? this.eTag,
          body: body ?? this.body,
        );
  }
}

@_i1.immutable
class SetsSetIdPosterGet200ResponseWebp extends SetsSetIdPosterGet200Response {
  const SetsSetIdPosterGet200ResponseWebp({
    required super.eTag,
    required this.body,
  });

  final _i3.TonikFile body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is SetsSetIdPosterGet200ResponseWebp &&
        other.eTag == this.eTag &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode {
    return _i2.Object.hashAll([this.eTag, this.body]);
  }

  SetsSetIdPosterGet200ResponseWebp Function({
    _i2.String? eTag,
    _i3.TonikFile? body,
  })
  get copyWith {
    return ({_i2.String? eTag, _i3.TonikFile? body}) =>
        SetsSetIdPosterGet200ResponseWebp(
          eTag: eTag ?? this.eTag,
          body: body ?? this.body,
        );
  }
}
