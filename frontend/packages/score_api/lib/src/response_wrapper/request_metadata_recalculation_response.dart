// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/problem_details.dart' as _i4;
import 'package:score_api/src/response/scores_metadata_recalculations_post202_response.dart'
    as _i2;

sealed class RequestMetadataRecalculationResponse {
  const RequestMetadataRecalculationResponse();
}

@_i1.immutable
class RequestMetadataRecalculationResponse202
    extends RequestMetadataRecalculationResponse {
  const RequestMetadataRecalculationResponse202({required this.body});

  final _i2.ScoresMetadataRecalculationsPost202Response body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RequestMetadataRecalculationResponse202 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RequestMetadataRecalculationResponse401
    extends RequestMetadataRecalculationResponse {
  const RequestMetadataRecalculationResponse401({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RequestMetadataRecalculationResponse401 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RequestMetadataRecalculationResponse403
    extends RequestMetadataRecalculationResponse {
  const RequestMetadataRecalculationResponse403({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RequestMetadataRecalculationResponse403 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RequestMetadataRecalculationResponse409
    extends RequestMetadataRecalculationResponse {
  const RequestMetadataRecalculationResponse409({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RequestMetadataRecalculationResponse409 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RequestMetadataRecalculationResponseDefault
    extends RequestMetadataRecalculationResponse {
  const RequestMetadataRecalculationResponseDefault({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RequestMetadataRecalculationResponseDefault &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
