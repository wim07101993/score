import 'package:score/helpers/json_map_extensions.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

class const ScoreViewSettings._({
  required final int transposition,
  required final List<String> hiddenParts,
  required final double zoom,
}) {
  new({
    required int transposition,
    required List<String> hiddenParts,
    required double zoom,
  }) : this._(
         transposition: transposition.clamp(minTransposition, maxTransposition),
         hiddenParts: hiddenParts,
         zoom: zoom.clamp(minZoom, maxZoom),
       );

  const new defaultView()
    : this._(
        transposition: 0,
        hiddenParts: const [],
        zoom: ScoreController.defaultZoom,
      );

  factory fromJson(Map json) {
    return ScoreViewSettings(
      transposition:
          json.get('transposition', parser: int.tryParse) ??
          defaultTransposition,
      hiddenParts: json.getList('hidden_parts'),
      zoom:
          json.get<num>('zoom', parser: num.tryParse)?.toDouble() ??
          ScoreController.defaultZoom,
    );
  }

  static const int defaultTransposition = 0;

  static const double minZoom = 0.5;
  static const double maxZoom = 4;

  static const int maxTransposition = 12;
  static const int minTransposition = -12;

  bool isHidden(String partId) => hiddenParts.contains(partId);

  @override
  bool operator ==(Object other) =>
      other is ScoreViewSettings &&
      other.transposition == transposition &&
      other.zoom == zoom &&
      other.hiddenParts.toSet().length == hiddenParts.toSet().length &&
      other.hiddenParts.toSet().containsAll(hiddenParts);

  @override
  int get hashCode => Object.hash(
    transposition,
    zoom,
    Object.hashAllUnordered(hiddenParts.toSet()),
  );

  Map<String, Object?> toJson() => {
    'transposition': transposition,
    'hidden_parts': hiddenParts,
    'zoom': zoom,
  };
}
