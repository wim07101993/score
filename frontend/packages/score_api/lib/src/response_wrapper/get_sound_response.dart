// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/problem_details.dart' as _i5;
import 'package:score_api/src/response/sounds_sound_name_get200_response.dart'
    as _i2;
import 'package:score_api/src/response/sounds_sound_name_get304_response.dart'
    as _i4;

sealed class GetSoundResponse {
  const GetSoundResponse();
}

@_i1.immutable
class GetSoundResponse200 extends GetSoundResponse {
  const GetSoundResponse200({required this.body});

  final _i2.SoundsSoundNameGet200Response body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSoundResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSoundResponse304 extends GetSoundResponse {
  const GetSoundResponse304({required this.body});

  final _i4.SoundsSoundNameGet304Response body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSoundResponse304 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSoundResponse400 extends GetSoundResponse {
  const GetSoundResponse400({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSoundResponse400 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSoundResponse401 extends GetSoundResponse {
  const GetSoundResponse401({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSoundResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSoundResponse403 extends GetSoundResponse {
  const GetSoundResponse403({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSoundResponse403 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSoundResponse404 extends GetSoundResponse {
  const GetSoundResponse404({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSoundResponse404 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSoundResponseDefault extends GetSoundResponse {
  const GetSoundResponseDefault({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSoundResponseDefault && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
