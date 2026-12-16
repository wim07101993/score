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
    return _i2.Object.hashAll([eTag, body]);
  }

  $$SetsSetIdPosterGet200ResponseJpegCopyWith<SetsSetIdPosterGet200ResponseJpeg>
  get copyWith => _SetsSetIdPosterGet200ResponseJpegCopyWith(this);
}

abstract class $$SetsSetIdPosterGet200ResponseJpegCopyWith<$Res> {
  factory $$SetsSetIdPosterGet200ResponseJpegCopyWith(
    SetsSetIdPosterGet200ResponseJpeg value,
  ) = _SetsSetIdPosterGet200ResponseJpegCopyWith<$Res>;

  $Res call({_i2.String? eTag, _i3.TonikFile? body});
  _i2.String get eTag;
  _i3.TonikFile get body;
}

class _SetsSetIdPosterGet200ResponseJpegCopyWith<$Res>
    implements $$SetsSetIdPosterGet200ResponseJpegCopyWith<$Res> {
  _SetsSetIdPosterGet200ResponseJpegCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final SetsSetIdPosterGet200ResponseJpeg _value;

  @_i2.override
  _i2.String get eTag => _value.eTag;

  @_i2.override
  _i3.TonikFile get body => _value.body;

  @_i2.override
  $Res call({_i2.Object? eTag = _sentinel, _i2.Object? body = _sentinel}) {
    return (SetsSetIdPosterGet200ResponseJpeg(
      eTag: _i2.identical(eTag, _sentinel) ? this.eTag : (eTag as _i2.String),
      body: _i2.identical(body, _sentinel)
          ? this.body
          : (body as _i3.TonikFile),
    ) as $Res);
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
    return _i2.Object.hashAll([eTag, body]);
  }

  $$SetsSetIdPosterGet200ResponsePngCopyWith<SetsSetIdPosterGet200ResponsePng>
  get copyWith => _SetsSetIdPosterGet200ResponsePngCopyWith(this);
}

abstract class $$SetsSetIdPosterGet200ResponsePngCopyWith<$Res> {
  factory $$SetsSetIdPosterGet200ResponsePngCopyWith(
    SetsSetIdPosterGet200ResponsePng value,
  ) = _SetsSetIdPosterGet200ResponsePngCopyWith<$Res>;

  $Res call({_i2.String? eTag, _i3.TonikFile? body});
  _i2.String get eTag;
  _i3.TonikFile get body;
}

class _SetsSetIdPosterGet200ResponsePngCopyWith<$Res>
    implements $$SetsSetIdPosterGet200ResponsePngCopyWith<$Res> {
  _SetsSetIdPosterGet200ResponsePngCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final SetsSetIdPosterGet200ResponsePng _value;

  @_i2.override
  _i2.String get eTag => _value.eTag;

  @_i2.override
  _i3.TonikFile get body => _value.body;

  @_i2.override
  $Res call({_i2.Object? eTag = _sentinel, _i2.Object? body = _sentinel}) {
    return (SetsSetIdPosterGet200ResponsePng(
      eTag: _i2.identical(eTag, _sentinel) ? this.eTag : (eTag as _i2.String),
      body: _i2.identical(body, _sentinel)
          ? this.body
          : (body as _i3.TonikFile),
    ) as $Res);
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
    return _i2.Object.hashAll([eTag, body]);
  }

  $$SetsSetIdPosterGet200ResponseWebpCopyWith<SetsSetIdPosterGet200ResponseWebp>
  get copyWith => _SetsSetIdPosterGet200ResponseWebpCopyWith(this);
}

abstract class $$SetsSetIdPosterGet200ResponseWebpCopyWith<$Res> {
  factory $$SetsSetIdPosterGet200ResponseWebpCopyWith(
    SetsSetIdPosterGet200ResponseWebp value,
  ) = _SetsSetIdPosterGet200ResponseWebpCopyWith<$Res>;

  $Res call({_i2.String? eTag, _i3.TonikFile? body});
  _i2.String get eTag;
  _i3.TonikFile get body;
}

class _SetsSetIdPosterGet200ResponseWebpCopyWith<$Res>
    implements $$SetsSetIdPosterGet200ResponseWebpCopyWith<$Res> {
  _SetsSetIdPosterGet200ResponseWebpCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final SetsSetIdPosterGet200ResponseWebp _value;

  @_i2.override
  _i2.String get eTag => _value.eTag;

  @_i2.override
  _i3.TonikFile get body => _value.body;

  @_i2.override
  $Res call({_i2.Object? eTag = _sentinel, _i2.Object? body = _sentinel}) {
    return (SetsSetIdPosterGet200ResponseWebp(
      eTag: _i2.identical(eTag, _sentinel) ? this.eTag : (eTag as _i2.String),
      body: _i2.identical(body, _sentinel)
          ? this.body
          : (body as _i3.TonikFile),
    ) as $Res);
  }
}
