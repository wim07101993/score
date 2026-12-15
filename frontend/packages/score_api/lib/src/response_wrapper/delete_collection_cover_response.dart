// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/collection.dart' as _i2;
import 'package:score_api/src/model/problem_details.dart' as _i4;

sealed class DeleteCollectionCoverResponse {
  const DeleteCollectionCoverResponse();
}

@_i1.immutable
class DeleteCollectionCoverResponse200 extends DeleteCollectionCoverResponse {
  const DeleteCollectionCoverResponse200({required this.body});

  final _i2.Collection body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is DeleteCollectionCoverResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}

@_i1.immutable
class DeleteCollectionCoverResponse400 extends DeleteCollectionCoverResponse {
  const DeleteCollectionCoverResponse400({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is DeleteCollectionCoverResponse400 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}

@_i1.immutable
class DeleteCollectionCoverResponse401 extends DeleteCollectionCoverResponse {
  const DeleteCollectionCoverResponse401({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is DeleteCollectionCoverResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}

@_i1.immutable
class DeleteCollectionCoverResponse403 extends DeleteCollectionCoverResponse {
  const DeleteCollectionCoverResponse403({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is DeleteCollectionCoverResponse403 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}

@_i1.immutable
class DeleteCollectionCoverResponse404 extends DeleteCollectionCoverResponse {
  const DeleteCollectionCoverResponse404({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is DeleteCollectionCoverResponse404 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}

@_i1.immutable
class DeleteCollectionCoverResponseDefault
    extends DeleteCollectionCoverResponse {
  const DeleteCollectionCoverResponseDefault({required this.body});

  final _i4.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is DeleteCollectionCoverResponseDefault &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => body.hashCode;
}
