// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i3;

@_i1.immutable
class SoundsSoundNameGet200Response {
  const SoundsSoundNameGet200Response({required this.eTag, required this.body});

  final _i2.String eTag;

  final _i3.TonikFile body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is SoundsSoundNameGet200Response &&
        other.eTag == this.eTag &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode {
    return _i2.Object.hashAll([this.eTag, this.body]);
  }

  SoundsSoundNameGet200Response Function({
    _i2.String? eTag,
    _i3.TonikFile? body,
  })
  get copyWith {
    return ({_i2.String? eTag, _i3.TonikFile? body}) =>
        SoundsSoundNameGet200Response(
          eTag: eTag ?? this.eTag,
          body: body ?? this.body,
        );
  }
}
