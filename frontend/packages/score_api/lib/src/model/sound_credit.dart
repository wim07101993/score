// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i4;
import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// One source the sounds of an instrument were made from.
@_i2.immutable
class SoundCredit extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const SoundCredit({
    required this.title,
    required this.makers,
    required this.source,
    required this.licence,
    required this.licenceText,
    required this.changes,
  });

  factory SoundCredit.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {
        r'title',
        r'makers',
        r'source',
        r'licence',
        r'licence_text',
        r'changes',
      },
      listKeys: {r'makers'},
      context: r'SoundCredit',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return SoundCredit(
      title: _$values[r'title'].decodeSimpleString(
        context: r'SoundCredit.title',
      ),
      makers: _$values[r'makers'].decodeSimpleStringList(
        context: r'SoundCredit.makers',
        isHeader: isHeader,
      ),
      source: _$values[r'source'].decodeSimpleString(
        context: r'SoundCredit.source',
      ),
      licence: _$values[r'licence'].decodeSimpleString(
        context: r'SoundCredit.licence',
      ),
      licenceText: _$values[r'licence_text'].decodeSimpleString(
        context: r'SoundCredit.licence_text',
      ),
      changes: _$values[r'changes'].decodeSimpleString(
        context: r'SoundCredit.changes',
      ),
    );
  }

  factory SoundCredit.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'SoundCredit');
    return SoundCredit(
      title: _$map[r'title'].decodeJsonString(context: r'SoundCredit.title'),
      makers: _$map[r'makers'].decodeJsonList<_i3.String>(
        context: r'SoundCredit.makers',
      ),
      source: _$map[r'source'].decodeJsonString(context: r'SoundCredit.source'),
      licence: _$map[r'licence'].decodeJsonString(
        context: r'SoundCredit.licence',
      ),
      licenceText: _$map[r'licence_text'].decodeJsonString(
        context: r'SoundCredit.licence_text',
      ),
      changes: _$map[r'changes'].decodeJsonString(
        context: r'SoundCredit.changes',
      ),
    );
  }

  factory SoundCredit.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {
        r'title',
        r'makers',
        r'source',
        r'licence',
        r'licence_text',
        r'changes',
      },
      listKeys: {r'makers'},
      context: r'SoundCredit',
    );
    return SoundCredit(
      title: _$values[r'title'].decodeFormString(context: r'SoundCredit.title'),
      makers: _$values[r'makers'].decodeFormStringList(
        context: r'SoundCredit.makers',
      ),
      source: _$values[r'source'].decodeFormString(
        context: r'SoundCredit.source',
      ),
      licence: _$values[r'licence'].decodeFormString(
        context: r'SoundCredit.licence',
      ),
      licenceText: _$values[r'licence_text'].decodeFormString(
        context: r'SoundCredit.licence_text',
      ),
      changes: _$values[r'changes'].decodeFormString(
        context: r'SoundCredit.changes',
      ),
    );
  }

  /// What the source is called.
  ///
  /// **Example**:
  /// ```
  /// VSCO 2: Community Edition
  /// ```
  final _i3.String title;

  /// Who made it.
  ///
  /// **Example**:
  /// ```json
  /// [
  ///   "Versilian Studios",
  ///   "Sam Gossner"
  /// ]
  /// ```
  final _i3.List<_i3.String> makers;

  /// Where it can be found, as a URL.
  ///
  /// **Example**:
  /// ```
  /// https://github.com/sgossner/VSCO-2-CE
  /// ```
  final _i3.String source;

  /// The licence it is shared under, as SPDX names it.
  ///
  /// **Example**:
  /// ```
  /// CC0-1.0
  /// ```
  final _i3.String licence;

  /// The notices and the licence, in full.
  final _i3.String licenceText;

  /// What was changed about it for playback.
  final _i3.String changes;

  @_i3.override
  _i3.Object? toJson() => {
    r'title': this.title,
    r'makers': this.makers,
    r'source': this.source,
    r'licence': this.licence,
    r'licence_text': this.licenceText,
    r'changes': this.changes,
  };

  SoundCredit Function({
    _i3.String? title,
    _i3.List<_i3.String>? makers,
    _i3.String? source,
    _i3.String? licence,
    _i3.String? licenceText,
    _i3.String? changes,
  })
  get copyWith {
    return ({
      _i3.String? title,
      _i3.List<_i3.String>? makers,
      _i3.String? source,
      _i3.String? licence,
      _i3.String? licenceText,
      _i3.String? changes,
    }) => SoundCredit(
      title: title ?? this.title,
      makers: makers ?? this.makers,
      source: source ?? this.source,
      licence: licence ?? this.licence,
      licenceText: licenceText ?? this.licenceText,
      changes: changes ?? this.changes,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i4.DeepCollectionEquality();
    return other is SoundCredit &&
        other.title == this.title &&
        _$deepEquals.equals(other.makers, this.makers) &&
        other.source == this.source &&
        other.licence == this.licence &&
        other.licenceText == this.licenceText &&
        other.changes == this.changes;
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i4.DeepCollectionEquality();
    return _i3.Object.hashAll([
      this.title,
      deepEquals.hash(this.makers),
      this.source,
      this.licence,
      this.licenceText,
      this.changes,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'title'] = _i1.PropertyValue.scalar(this.title);
    _$result[r'makers'] = _i1.PropertyValue.array(this.makers);
    _$result[r'source'] = _i1.PropertyValue.scalar(this.source);
    _$result[r'licence'] = _i1.PropertyValue.scalar(this.licence);
    _$result[r'licence_text'] = _i1.PropertyValue.scalar(this.licenceText);
    _$result[r'changes'] = _i1.PropertyValue.scalar(this.changes);
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode SoundCredit: complex types cannot be URI-encoded',
    );
  }
}
