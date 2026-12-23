// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/problem_details.dart' as _i5;
import 'package:score_api/src/response/sets_set_id_poster_get200_response.dart'
    as _i2;
import 'package:score_api/src/response/sets_set_id_poster_get304_response.dart'
    as _i4;

sealed class GetSetPosterResponse {
  const GetSetPosterResponse();
}

@_i1.immutable
class GetSetPosterResponse200 extends GetSetPosterResponse {
  const GetSetPosterResponse200({required this.body});

  final _i2.SetsSetIdPosterGet200Response body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSetPosterResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetPosterResponse304 extends GetSetPosterResponse {
  const GetSetPosterResponse304({required this.body});

  final _i4.SetsSetIdPosterGet304Response body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSetPosterResponse304 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetPosterResponse400 extends GetSetPosterResponse {
  const GetSetPosterResponse400({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSetPosterResponse400 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetPosterResponse401 extends GetSetPosterResponse {
  const GetSetPosterResponse401({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSetPosterResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetPosterResponse403 extends GetSetPosterResponse {
  const GetSetPosterResponse403({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSetPosterResponse403 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetPosterResponse404 extends GetSetPosterResponse {
  const GetSetPosterResponse404({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSetPosterResponse404 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetPosterResponseDefault extends GetSetPosterResponse {
  const GetSetPosterResponseDefault({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetSetPosterResponseDefault && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
