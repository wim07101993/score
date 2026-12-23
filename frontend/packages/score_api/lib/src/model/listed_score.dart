// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/deleted_resource.dart' as _i4;
import 'package:score_api/src/model/score.dart' as _i5;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// A score as the change window lists it: its metadata while it exists, and as
/// nothing but its id and when it was deleted once it is gone.
///
@_i2.immutable
sealed class ListedScore implements _i1.ParameterEncodable, _i1.UriEncodable {
  const ListedScore();

  factory ListedScore.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    try {
      return ListedScoreDeletedResource(
        _i4.DeletedResource.fromSimple(
          value,
          explode: explode,
          isHeader: isHeader,
        ),
      );
    } on _i1.DecodingException catch (_) {
    } on _i3.FormatException catch (_) {}
    try {
      return ListedScoreScore(
        _i5.Score.fromSimple(value, explode: explode, isHeader: isHeader),
      );
    } on _i1.DecodingException catch (_) {
    } on _i3.FormatException catch (_) {}
    throw _i1.SimpleDecodingException(r'Invalid simple value for ListedScore');
  }

  factory ListedScore.fromForm(_i3.String? value, {required _i3.bool explode}) {
    try {
      return ListedScoreDeletedResource(
        _i4.DeletedResource.fromForm(value, explode: explode),
      );
    } on _i1.DecodingException catch (_) {
    } on _i3.FormatException catch (_) {}
    try {
      return ListedScoreScore(_i5.Score.fromForm(value, explode: explode));
    } on _i1.DecodingException catch (_) {
    } on _i3.FormatException catch (_) {}
    throw _i1.SimpleDecodingException(r'Invalid form value for ListedScore');
  }

  factory ListedScore.fromJson(_i3.Object? json) {
    try {
      return ListedScoreDeletedResource(_i4.DeletedResource.fromJson(json));
    } on _i3.Object catch (_) {}
    try {
      return ListedScoreScore(_i5.Score.fromJson(json));
    } on _i3.Object catch (_) {}
    throw _i1.JsonDecodingException(r'Invalid JSON for ListedScore');
  }

  _i1.EncodingShape get currentEncodingShape {
    return switch (this) {
      ListedScoreScore(:final value) => value.currentEncodingShape,
      ListedScoreDeletedResource(:final value) => value.currentEncodingShape,
    };
  }

  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    return switch (this) {
      ListedScoreScore(:final value) => value.parameterProperties(
        allowEmpty: allowEmpty,
      ),
      ListedScoreDeletedResource(:final value) => value.parameterProperties(
        allowEmpty: allowEmpty,
      ),
    };
  }

  @_i3.override
  _i3.String toSimple({
    required _i3.bool explode,
    required _i3.bool allowEmpty,
    _i3.bool literal = false,
  }) {
    return switch (this) {
      ListedScoreScore(:final value) => value.toSimple(
        explode: explode,
        allowEmpty: allowEmpty,
        literal: literal,
      ),
      ListedScoreDeletedResource(:final value) => value.toSimple(
        explode: explode,
        allowEmpty: allowEmpty,
        literal: literal,
      ),
    };
  }

  @_i3.override
  _i3.List<_i1.ParameterEntry> toForm(
    _i3.String paramName, {
    required _i3.bool explode,
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
    _i3.Map<_i3.String, _i1.FormFieldEncoding> fieldEncodings = const {},
  }) {
    return switch (this) {
      ListedScoreScore(:final value) => value.toForm(
        paramName,
        explode: explode,
        allowEmpty: allowEmpty,
        useQueryComponent: useQueryComponent,
        allowReserved: allowReserved,
        fieldEncodings: fieldEncodings,
        textEncoding: textEncoding,
      ),
      ListedScoreDeletedResource(:final value) => value.toForm(
        paramName,
        explode: explode,
        allowEmpty: allowEmpty,
        useQueryComponent: useQueryComponent,
        allowReserved: allowReserved,
        fieldEncodings: fieldEncodings,
        textEncoding: textEncoding,
      ),
    };
  }

  @_i3.override
  _i3.String toLabel({
    required _i3.bool explode,
    required _i3.bool allowEmpty,
  }) {
    return switch (this) {
      ListedScoreScore(:final value) => value.toLabel(
        explode: explode,
        allowEmpty: allowEmpty,
      ),
      ListedScoreDeletedResource(:final value) => value.toLabel(
        explode: explode,
        allowEmpty: allowEmpty,
      ),
    };
  }

  @_i3.override
  _i3.String toMatrix(
    _i3.String paramName, {
    required _i3.bool explode,
    required _i3.bool allowEmpty,
  }) {
    return switch (this) {
      ListedScoreScore(:final value) => value.toMatrix(
        paramName,
        explode: explode,
        allowEmpty: allowEmpty,
      ),
      ListedScoreDeletedResource(:final value) => value.toMatrix(
        paramName,
        explode: explode,
        allowEmpty: allowEmpty,
      ),
    };
  }

  @_i3.override
  _i3.List<_i1.ParameterEntry> toDeepObject(
    _i3.String paramName, {
    required _i3.bool explode,
    required _i3.bool allowEmpty,
    _i3.bool allowReserved = false,
  }) {
    return parameterProperties(allowEmpty: allowEmpty).toDeepObject(
      paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
    );
  }

  @_i3.override
  _i3.List<_i1.ParameterEntry> toPipeDelimited(
    _i3.String paramName, {
    required _i3.bool allowEmpty,
    _i3.bool allowReserved = false,
  }) {
    return parameterProperties(allowEmpty: allowEmpty).toPipeDelimited(
      paramName,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
    );
  }

  @_i3.override
  _i3.List<_i1.ParameterEntry> toSpaceDelimited(
    _i3.String paramName, {
    required _i3.bool allowEmpty,
    _i3.bool allowReserved = false,
  }) {
    return parameterProperties(allowEmpty: allowEmpty).toSpaceDelimited(
      paramName,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
    );
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    return switch (this) {
      ListedScoreScore() => throw _i1.EncodingException(
        r'Cannot uriEncode ListedScore: variant contains complex type',
      ),
      ListedScoreDeletedResource() => throw _i1.EncodingException(
        r'Cannot uriEncode ListedScore: variant contains complex type',
      ),
    };
  }

  @_i3.override
  _i3.Object? toJson() {
    final (_i3.dynamic _$json, _i3.String? _$discriminator) = switch (this) {
      ListedScoreScore(:final value) => (value.toJson(), null),

      ListedScoreDeletedResource(:final value) => (value.toJson(), null),
    };
    return _$json;
  }
}

@_i2.immutable
class ListedScoreScore extends ListedScore {
  const ListedScoreScore(this.value);

  final _i5.Score value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListedScoreScore && other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}

@_i2.immutable
class ListedScoreDeletedResource extends ListedScore {
  const ListedScoreDeletedResource(this.value);

  final _i4.DeletedResource value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListedScoreDeletedResource && other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}
