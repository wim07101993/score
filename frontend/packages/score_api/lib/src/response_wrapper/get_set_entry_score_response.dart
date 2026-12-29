// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/problem_details.dart' as _i3;

sealed class GetSetEntryScoreResponse {
  const GetSetEntryScoreResponse();
}

@_i1.immutable
class GetSetEntryScoreResponse200 extends GetSetEntryScoreResponse {
  const GetSetEntryScoreResponse200({required this.body});

  final _i2.String body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is GetSetEntryScoreResponse200 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetEntryScoreResponse400 extends GetSetEntryScoreResponse {
  const GetSetEntryScoreResponse400({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is GetSetEntryScoreResponse400 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetEntryScoreResponse401 extends GetSetEntryScoreResponse {
  const GetSetEntryScoreResponse401({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is GetSetEntryScoreResponse401 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetEntryScoreResponse403 extends GetSetEntryScoreResponse {
  const GetSetEntryScoreResponse403({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is GetSetEntryScoreResponse403 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetEntryScoreResponse404 extends GetSetEntryScoreResponse {
  const GetSetEntryScoreResponse404({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is GetSetEntryScoreResponse404 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetSetEntryScoreResponseDefault extends GetSetEntryScoreResponse {
  const GetSetEntryScoreResponseDefault({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is GetSetEntryScoreResponseDefault && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}
