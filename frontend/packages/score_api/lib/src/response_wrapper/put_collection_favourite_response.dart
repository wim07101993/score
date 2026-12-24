// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/problem_details.dart' as _i3;

sealed class PutCollectionFavouriteResponse {
  const PutCollectionFavouriteResponse();
}

@_i1.immutable
class PutCollectionFavouriteResponse204 extends PutCollectionFavouriteResponse {
  const PutCollectionFavouriteResponse204();

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is PutCollectionFavouriteResponse204;
  }

  @_i2.override
  _i2.int get hashCode => this.runtimeType.hashCode;
}

@_i1.immutable
class PutCollectionFavouriteResponse400 extends PutCollectionFavouriteResponse {
  const PutCollectionFavouriteResponse400({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is PutCollectionFavouriteResponse400 &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class PutCollectionFavouriteResponse401 extends PutCollectionFavouriteResponse {
  const PutCollectionFavouriteResponse401({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is PutCollectionFavouriteResponse401 &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class PutCollectionFavouriteResponse403 extends PutCollectionFavouriteResponse {
  const PutCollectionFavouriteResponse403({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is PutCollectionFavouriteResponse403 &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class PutCollectionFavouriteResponse404 extends PutCollectionFavouriteResponse {
  const PutCollectionFavouriteResponse404({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is PutCollectionFavouriteResponse404 &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class PutCollectionFavouriteResponseDefault
    extends PutCollectionFavouriteResponse {
  const PutCollectionFavouriteResponseDefault({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is PutCollectionFavouriteResponseDefault &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}
