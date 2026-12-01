import 'package:score/helpers/json_map_extensions.dart';

class ScoreViewSettings {
  ScoreViewSettings({
    required int transposition,
    required List<String> hiddenParts,
    required double zoom,
  }) : this._(
         transposition: transposition.clamp(minTransposition, maxTransposition),
         hiddenParts: hiddenParts,
         zoom: zoom.clamp(minZoom, maxZoom),
       );

  const ScoreViewSettings._({
    required this.transposition,
    required this.hiddenParts,
    required this.zoom,
  });

  const ScoreViewSettings.defaultView()
    : this._(
        transposition: 0,
        hiddenParts: const [],
        zoom: 1,
      );

  factory ScoreViewSettings.fromJson(Map json) {
    return ScoreViewSettings(
      transposition:
          json.get('transposition', parser: int.tryParse) ??
          defaultTransposition,
      hiddenParts: json.getList('hidden_parts'),
      zoom:
          json.get<num>('zoom', parser: num.tryParse)?.toDouble() ??
          defaultZoom,
    );
  }

  static const int defaultTransposition = 0;
  static const double defaultZoom = 1;

  // TODO remove these consts once songbird publishes them
  static const double minZoom = 0.25;
  static const double maxZoom = 6;

  static const int maxTransposition = 12;
  static const int minTransposition = -12;

  final int transposition;
  final List<String> hiddenParts;
  final double zoom;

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
