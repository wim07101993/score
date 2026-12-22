// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/problem_details.dart' as _i5;
import 'package:score_api/src/response/collections_collection_id_cover_get200_response.dart'
    as _i2;
import 'package:score_api/src/response/collections_collection_id_cover_get304_response.dart'
    as _i4;

sealed class GetCollectionCoverResponse {
  const GetCollectionCoverResponse();
}

@_i1.immutable
class GetCollectionCoverResponse200 extends GetCollectionCoverResponse {
  const GetCollectionCoverResponse200({required this.body});

  final _i2.CollectionsCollectionIdCoverGet200Response body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetCollectionCoverResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetCollectionCoverResponse304 extends GetCollectionCoverResponse {
  const GetCollectionCoverResponse304({required this.body});

  final _i4.CollectionsCollectionIdCoverGet304Response body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetCollectionCoverResponse304 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetCollectionCoverResponse400 extends GetCollectionCoverResponse {
  const GetCollectionCoverResponse400({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetCollectionCoverResponse400 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetCollectionCoverResponse401 extends GetCollectionCoverResponse {
  const GetCollectionCoverResponse401({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetCollectionCoverResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetCollectionCoverResponse403 extends GetCollectionCoverResponse {
  const GetCollectionCoverResponse403({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetCollectionCoverResponse403 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetCollectionCoverResponse404 extends GetCollectionCoverResponse {
  const GetCollectionCoverResponse404({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetCollectionCoverResponse404 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetCollectionCoverResponseDefault extends GetCollectionCoverResponse {
  const GetCollectionCoverResponseDefault({required this.body});

  final _i5.ProblemDetails body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetCollectionCoverResponseDefault &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
