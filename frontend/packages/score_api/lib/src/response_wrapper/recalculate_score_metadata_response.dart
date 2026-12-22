// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/problem_details.dart' as _i4;
import 'package:score_api/src/model/recalculation.dart' as _i2;

sealed class RecalculateScoreMetadataResponse {
  const RecalculateScoreMetadataResponse();
}

@_i1.immutable
class RecalculateScoreMetadataResponse200
    extends RecalculateScoreMetadataResponse {
  const RecalculateScoreMetadataResponse200({required this.body});

  final _i2.Recalculation body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RecalculateScoreMetadataResponse200 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}

@_i1.immutable
class RecalculateScoreMetadataResponse401
    extends RecalculateScoreMetadataResponse {
  const RecalculateScoreMetadataResponse401({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RecalculateScoreMetadataResponse401 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}

@_i1.immutable
class RecalculateScoreMetadataResponse403
    extends RecalculateScoreMetadataResponse {
  const RecalculateScoreMetadataResponse403({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RecalculateScoreMetadataResponse403 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}

@_i1.immutable
class RecalculateScoreMetadataResponseDefault
    extends RecalculateScoreMetadataResponse {
  const RecalculateScoreMetadataResponseDefault({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RecalculateScoreMetadataResponseDefault &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}
