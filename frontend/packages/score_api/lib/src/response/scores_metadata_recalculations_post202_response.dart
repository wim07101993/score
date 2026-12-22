// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;
import 'package:score_api/src/model/recalculation.dart' as _i3;

@_i1.immutable
class ScoresMetadataRecalculationsPost202Response {
  const ScoresMetadataRecalculationsPost202Response({
    required this.location,
    required this.body,
  });

  final _i2.String location;

  final _i3.Recalculation body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is ScoresMetadataRecalculationsPost202Response &&
        other.location == this.location &&
        other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode {
    return _i2.Object.hashAll([location, body]);
  }

  $$ScoresMetadataRecalculationsPost202ResponseCopyWith<
    ScoresMetadataRecalculationsPost202Response
  >
  get copyWith => _ScoresMetadataRecalculationsPost202ResponseCopyWith(this);
}

abstract class $$ScoresMetadataRecalculationsPost202ResponseCopyWith<$Res> {
  factory $$ScoresMetadataRecalculationsPost202ResponseCopyWith(
    ScoresMetadataRecalculationsPost202Response value,
  ) = _ScoresMetadataRecalculationsPost202ResponseCopyWith<$Res>;

  $Res call({_i2.String? location, _i3.Recalculation? body});
  _i2.String get location;
  _i3.Recalculation get body;
}

class _ScoresMetadataRecalculationsPost202ResponseCopyWith<$Res>
    implements $$ScoresMetadataRecalculationsPost202ResponseCopyWith<$Res> {
  _ScoresMetadataRecalculationsPost202ResponseCopyWith(this._value);

  static const _sentinel = _i2.Object();

  final ScoresMetadataRecalculationsPost202Response _value;

  @_i2.override
  _i2.String get location => _value.location;

  @_i2.override
  _i3.Recalculation get body => _value.body;

  @_i2.override
  $Res call({_i2.Object? location = _sentinel, _i2.Object? body = _sentinel}) {
    return (ScoresMetadataRecalculationsPost202Response(
      location: _i2.identical(location, _sentinel)
          ? this.location
          : (location as _i2.String),
      body: _i2.identical(body, _sentinel)
          ? this.body
          : (body as _i3.Recalculation),
    ) as $Res);
  }
}
