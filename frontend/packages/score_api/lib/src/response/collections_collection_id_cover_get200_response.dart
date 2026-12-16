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
    return _i2.Object.hashAll([eTag, body]);
  }

  $$CollectionsCollectionIdCoverGet200ResponsePngCopyWith<
    CollectionsCollectionIdCoverGet200ResponsePng
  >
  get copyWith => _CollectionsCollectionIdCoverGet200ResponsePngCopyWith(this);
}

abstract class $$CollectionsCollectionIdCoverGet200ResponsePngCopyWith<$Res> {
  factory $$CollectionsCollectionIdCoverGet200ResponsePngCopyWith(
    CollectionsCollectionIdCoverGet200ResponsePng value,
  ) = _CollectionsCollectionIdCoverGet200ResponsePngCopyWith<$Res>;

  $Res call({_i2.String? eTag, _i3.TonikFile? body});
  _i2.String get eTag;
  _i3.TonikFile get body;
}

class _CollectionsCollectionIdCoverGet200ResponsePngCopyWith<$Res>
    implements $$CollectionsCollectionIdCoverGet200ResponsePngCopyWith<$Res> {
  _CollectionsCollectionIdCoverGet200ResponsePngCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final CollectionsCollectionIdCoverGet200ResponsePng _value;

  @_i2.override
  _i2.String get eTag => _value.eTag;

  @_i2.override
  _i3.TonikFile get body => _value.body;

  @_i2.override
  $Res call({_i2.Object? eTag = _sentinel, _i2.Object? body = _sentinel}) {
    return (CollectionsCollectionIdCoverGet200ResponsePng(
      eTag: _i2.identical(eTag, _sentinel) ? this.eTag : (eTag as _i2.String),
      body: _i2.identical(body, _sentinel)
          ? this.body
          : (body as _i3.TonikFile),
    ) as $Res);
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
    return _i2.Object.hashAll([eTag, body]);
  }

  $$CollectionsCollectionIdCoverGet200ResponseJpegCopyWith<
    CollectionsCollectionIdCoverGet200ResponseJpeg
  >
  get copyWith => _CollectionsCollectionIdCoverGet200ResponseJpegCopyWith(this);
}

abstract class $$CollectionsCollectionIdCoverGet200ResponseJpegCopyWith<$Res> {
  factory $$CollectionsCollectionIdCoverGet200ResponseJpegCopyWith(
    CollectionsCollectionIdCoverGet200ResponseJpeg value,
  ) = _CollectionsCollectionIdCoverGet200ResponseJpegCopyWith<$Res>;

  $Res call({_i2.String? eTag, _i3.TonikFile? body});
  _i2.String get eTag;
  _i3.TonikFile get body;
}

class _CollectionsCollectionIdCoverGet200ResponseJpegCopyWith<$Res>
    implements $$CollectionsCollectionIdCoverGet200ResponseJpegCopyWith<$Res> {
  _CollectionsCollectionIdCoverGet200ResponseJpegCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final CollectionsCollectionIdCoverGet200ResponseJpeg _value;

  @_i2.override
  _i2.String get eTag => _value.eTag;

  @_i2.override
  _i3.TonikFile get body => _value.body;

  @_i2.override
  $Res call({_i2.Object? eTag = _sentinel, _i2.Object? body = _sentinel}) {
    return (CollectionsCollectionIdCoverGet200ResponseJpeg(
      eTag: _i2.identical(eTag, _sentinel) ? this.eTag : (eTag as _i2.String),
      body: _i2.identical(body, _sentinel)
          ? this.body
          : (body as _i3.TonikFile),
    ) as $Res);
  }
}
