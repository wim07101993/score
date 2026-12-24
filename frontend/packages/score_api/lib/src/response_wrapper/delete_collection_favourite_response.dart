// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/problem_details.dart' as _i3;

sealed class DeleteCollectionFavouriteResponse {
  const DeleteCollectionFavouriteResponse();
}

@_i1.immutable
class DeleteCollectionFavouriteResponse204
    extends DeleteCollectionFavouriteResponse {
  const DeleteCollectionFavouriteResponse204();

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCollectionFavouriteResponse204;
  }

  @_i2.override
  _i2.int get hashCode => this.runtimeType.hashCode;
}

@_i1.immutable
class DeleteCollectionFavouriteResponse400
    extends DeleteCollectionFavouriteResponse {
  const DeleteCollectionFavouriteResponse400({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCollectionFavouriteResponse400 &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class DeleteCollectionFavouriteResponse401
    extends DeleteCollectionFavouriteResponse {
  const DeleteCollectionFavouriteResponse401({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCollectionFavouriteResponse401 &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class DeleteCollectionFavouriteResponse403
    extends DeleteCollectionFavouriteResponse {
  const DeleteCollectionFavouriteResponse403({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCollectionFavouriteResponse403 &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class DeleteCollectionFavouriteResponse404
    extends DeleteCollectionFavouriteResponse {
  const DeleteCollectionFavouriteResponse404({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCollectionFavouriteResponse404 &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class DeleteCollectionFavouriteResponseDefault
    extends DeleteCollectionFavouriteResponse {
  const DeleteCollectionFavouriteResponseDefault({required this.body});

  final _i3.ProblemDetails body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCollectionFavouriteResponseDefault &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}
