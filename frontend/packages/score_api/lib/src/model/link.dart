// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:score_api/src/model/score.dart' as _i4;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// A link to one score: a way of reading it that asks for no account and no
/// role, and that stops working by itself.
///
/// Whoever holds the id of a link can read the score it opens until
/// `expires_at`, and nothing else: not the other scores, not the sets or the
/// collections the score is in. A link that has run out is not there any more,
/// and is answered the way one that never was is.
///
@_i2.immutable
class Link extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Link({required this.id, required this.expiresAt, required this.score});

  factory Link.fromSimple(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for Link: contains complex types',
    );
  }

  factory Link.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Link');
    return Link(
      id: _$map[r'id'].decodeJsonString(context: r'Link.id'),
      expiresAt: _$map[r'expires_at'].decodeJsonDateTime(
        context: r'Link.expires_at',
      ),
      score: _i4.Score.fromJson(_$map[r'score']),
    );
  }

  factory Link.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for Link: contains complex types',
    );
  }

  /// The id of the link, given by the server. The link is opened at
  /// `/links/{linkId}`, and holding the id is the whole of what it takes.
  ///
  final _i3.String id;

  /// Until when the link works, by the server's clock. From this moment on it
  /// opens nothing.
  ///
  final _i3.DateTime expiresAt;

  /// The score the link opens, as it is now: what its document says about
  /// itself, corrections included.
  ///
  /// Its `tags` are always empty here. They are what the library files the
  /// score under rather than anything the score says, and a link hands over
  /// the score, not the library.
  ///
  final _i4.Score score;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': id,
    r'expires_at': expiresAt.toTimeZonedIso8601String(),
    r'score': score.toJson(),
  };

  $$LinkCopyWith<Link> get copyWith => _LinkCopyWith(this);

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is Link &&
        other.id == this.id &&
        other.expiresAt == this.expiresAt &&
        other.score == this.score;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([id, expiresAt, score]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for Link: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Link: complex types cannot be URI-encoded',
    );
  }
}

abstract class $$LinkCopyWith<$Res> {
  factory $$LinkCopyWith(Link value) = _LinkCopyWith<$Res>;

  $Res call({_i3.String? id, _i3.DateTime? expiresAt, _i4.Score? score});
  _i3.String get id;
  _i3.DateTime get expiresAt;
  _i4.Score get score;
}

class _LinkCopyWith<$Res> implements $$LinkCopyWith<$Res> {
  _LinkCopyWith(this._value);

  static const _sentinel = _i3.Object();

  final Link _value;

  @_i3.override
  _i3.String get id => _value.id;

  @_i3.override
  _i3.DateTime get expiresAt => _value.expiresAt;

  @_i3.override
  _i4.Score get score => _value.score;

  @_i3.override
  $Res call({
    _i3.Object? id = _sentinel,
    _i3.Object? expiresAt = _sentinel,
    _i3.Object? score = _sentinel,
  }) {
    return (Link(
      id: _i3.identical(id, _sentinel) ? this.id : (id as _i3.String),
      expiresAt: _i3.identical(expiresAt, _sentinel)
          ? this.expiresAt
          : (expiresAt as _i3.DateTime),
      score: _i3.identical(score, _sentinel)
          ? this.score
          : (score as _i4.Score),
    ) as $Res);
  }
}
