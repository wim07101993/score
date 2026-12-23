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
    return _i2.Object.hashAll([this.location, this.body]);
  }

  ScoresMetadataRecalculationsPost202Response Function({
    _i2.String? location,
    _i3.Recalculation? body,
  })
  get copyWith {
    return ({_i2.String? location, _i3.Recalculation? body}) =>
        ScoresMetadataRecalculationsPost202Response(
          location: location ?? this.location,
          body: body ?? this.body,
        );
  }
}
