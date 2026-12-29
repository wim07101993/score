import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/search.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/helpers/json_map_extensions.dart';

class const CollectionEntry({
  required final String id,
  required final String scoreId,

  /// What the piece is called in this collection, when that is not what its
  /// score is called. Empty for a piece that is called by its score.
  final String title = '',
  final String description = '',
  final int transposition = 0,
  final ScoreViewSettings view = const ScoreViewSettings.defaultView(),
}) {
  factory fromJson(Map json) {
    return CollectionEntry(
      id:
          json.get('id') ??
          (throw Exception('no id provided for collection entry')),
      scoreId:
          scoreIdOf(json['score_id']) ??
          (throw Exception('no score provided for collection entry')),
      title: json.get<String>('title') ?? '',
      description: json.get<String>('description') ?? '',
      transposition: json.get('transposition', parser: int.tryParse) ?? 0,
      view:
          json.getObject('view', ScoreViewSettings.fromJson) ??
          const ScoreViewSettings.defaultView(),
    );
  }

  int get combinedTransposition => (transposition + view.transposition).clamp(
    ScoreViewSettings.minTransposition,
    ScoreViewSettings.maxTransposition,
  );

  static List<CollectionEntry> sortByTitle(
    Iterable<CollectionEntry> entries,
    String? Function(String scoreId) titleOf,
  ) {
    String keyOf(CollectionEntry entry) => forSearch(entry.nameWith(titleOf));

    return [...entries]..sort((a, b) {
      final byName = keyOf(a).compareTo(keyOf(b));
      return byName != 0 ? byName : a.id.compareTo(b.id);
    });
  }

  /// By the title of each score, whatever the collection calls it. Unlike
  /// [sortByTitle], giving a piece a title does not move it.
  static List<CollectionEntry> sortByScoreTitle(
    Iterable<CollectionEntry> entries,
    String? Function(String scoreId) titleOf,
  ) {
    final byId = {for (final entry in entries) entry.id: entry};
    return [
      for (final untitled in sortByTitle(
        entries.map((entry) => entry.copyWith(title: '')),
        titleOf,
      ))
        byId[untitled.id]!,
    ];
  }

  String nameWith(String? Function(String scoreId) titleOf) =>
      title.trim().isNotEmpty
      ? title.trim()
      : titleOf(scoreId) ?? 'Not on this device yet';

  CollectionEntry copyWith({
    String? scoreId,
    String? title,
    String? description,
    int? transposition,
    ScoreViewSettings? view,
  }) => CollectionEntry(
    id: id,
    scoreId: scoreId ?? this.scoreId,
    title: title ?? this.title,
    description: description ?? this.description,
    transposition: transposition ?? this.transposition,
    view: view ?? this.view,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'score_id': scoreId,
    'title': title,
    'description': description,
    'transposition': transposition,
    'view': view.toJson(),
  };
}
