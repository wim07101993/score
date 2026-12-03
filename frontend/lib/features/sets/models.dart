import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/helpers/json_map_extensions.dart';
import 'package:score/storage/clients.dart';

class const ScoreSet({
  @override required final String id,
  @override required final DateTime lastChangedAt,
  required final String title,
  required final String description,
  required final List<SetEntry> entries,
  required final List<String> sharedWith,
  required final bool isOwner,
}) implements SyncableModel {
  factory ScoreSet.fromJson(Map json) {
    return ScoreSet(
      id: json.get(idFieldKey) ?? (throw Exception('no id provided for set')),
      title: json.get<String>('title') ?? '',
      description: json.get<String>('description') ?? '',
      entries: json
          .getList<Map>('entries')
          .map(SetEntry.fromJson)
          .toList(growable: false),
      sharedWith: json.getList('shared_with'),
      isOwner: json.get<bool>('is_owner') ?? true,
      lastChangedAt:
          json.get(lastChangedAtFieldKey, parser: DateTime.tryParse) ??
          beginningOfTime,
    );
  }

  static const String lastChangedAtFieldKey = 'last_changed_at';
  static const String idFieldKey = 'id';

  String get displayTitle => title.trim().isEmpty ? 'Untitled set' : title;

  ScoreSet copyWith({
    String? title,
    String? description,
    List<SetEntry>? entries,
    List<String>? sharedWith,
    bool? isOwner,
    DateTime? lastChangedAt,
  }) => ScoreSet(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    entries: entries ?? this.entries,
    sharedWith: sharedWith ?? this.sharedWith,
    isOwner: isOwner ?? this.isOwner,
    lastChangedAt: lastChangedAt ?? this.lastChangedAt,
  );

  Map<String, Object?> toJson() => {
    idFieldKey: id,
    'title': title,
    'description': description,
    'entries': entries.map((entry) => entry.toJson()).toList(growable: false),
    'shared_with': sharedWith,
    'is_owner': isOwner,
    lastChangedAtFieldKey: lastChangedAt.toUtc().toIso8601String(),
  };
}

String? scoreIdOf(Object? value) {
  if (value == null) return null;
  final id = '$value'.trim();
  return id.isEmpty || id == 'null' ? null : id;
}

class const SetEntry({
  required final String id,
  required final String? scoreId,
  required final String description,
  required final int transposition,
  final ScoreViewSettings view = const ScoreViewSettings.defaultView(),
}) {
  factory SetEntry.fromJson(Map json) {
    return SetEntry(
      id: '${json['id']}',
      scoreId: scoreIdOf(json['score_id']),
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

  SetEntry copyWith({
    String? scoreId,
    String? description,
    int? transposition,
    ScoreViewSettings? view,
  }) => SetEntry(
    id: id,
    scoreId: scoreId ?? this.scoreId,
    description: description ?? this.description,
    transposition: transposition ?? this.transposition,
    view: view ?? this.view,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'score_id': scoreId,
    'description': description,
    'transposition': transposition,
    'view': view.toJson(),
  };
}

List<String> addressesOf(Iterable<String> addresses) {
  final seen = <String>[];
  for (final address in addresses) {
    final trimmed = address.trim().toLowerCase();
    if (trimmed.isNotEmpty && !seen.contains(trimmed)) {
      seen.add(trimmed);
    }
  }
  return seen;
}

List<String> addressesIn(String text) =>
    addressesOf(text.split(RegExp(r'[\n,;]')));
