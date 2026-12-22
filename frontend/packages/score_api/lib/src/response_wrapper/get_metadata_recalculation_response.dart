// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/problem_details.dart' as _i4;
import 'package:score_api/src/model/recalculation.dart' as _i2;

sealed class GetMetadataRecalculationResponse {
  const GetMetadataRecalculationResponse();
}

@_i1.immutable
class GetMetadataRecalculationResponse200
    extends GetMetadataRecalculationResponse {
  const GetMetadataRecalculationResponse200({required this.body});

  final _i2.Recalculation body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetMetadataRecalculationResponse200 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetMetadataRecalculationResponse400
    extends GetMetadataRecalculationResponse {
  const GetMetadataRecalculationResponse400({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetMetadataRecalculationResponse400 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetMetadataRecalculationResponse401
    extends GetMetadataRecalculationResponse {
  const GetMetadataRecalculationResponse401({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetMetadataRecalculationResponse401 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetMetadataRecalculationResponse403
    extends GetMetadataRecalculationResponse {
  const GetMetadataRecalculationResponse403({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetMetadataRecalculationResponse403 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetMetadataRecalculationResponse404
    extends GetMetadataRecalculationResponse {
  const GetMetadataRecalculationResponse404({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetMetadataRecalculationResponse404 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetMetadataRecalculationResponseDefault
    extends GetMetadataRecalculationResponse {
  const GetMetadataRecalculationResponseDefault({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetMetadataRecalculationResponseDefault &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
