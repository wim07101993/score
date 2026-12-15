import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/helpers/json_map_extensions.dart';
import 'package:score/storage/clients.dart';

class const Collection({
  @override required final String id,
  @override required final DateTime lastChangedAt,
  required final String title,
  required final String description,
  required final List<CollectionEntry> entries,
  required final List<String> sharedWith,
  required final bool isOwner,
  final CollectionCover? cover,
}) implements SyncableModel {
  factory fromJson(Map json) {
    return Collection(
      id:
          json.get(idFieldKey) ??
          (throw Exception('no id provided for collection')),
      title: json.get<String>('title') ?? '',
      description: json.get<String>('description') ?? '',
      entries: json
          .getList<Map>('entries')
          .where((entry) => scoreIdOf(entry['score_id']) != null)
          .map(CollectionEntry.fromJson)
          .toList(growable: false),
      sharedWith: json.getList('shared_with'),
      isOwner: json.get<bool>('is_owner') ?? true,
      cover: json.getObject('cover', CollectionCover.fromJson),
      lastChangedAt:
          json.get(lastChangedAtFieldKey, parser: DateTime.tryParse) ??
          beginningOfTime,
    );
  }

  static const String lastChangedAtFieldKey = 'last_changed_at';
  static const String idFieldKey = 'id';

  String get displayTitle =>
      title.trim().isEmpty ? 'Untitled collection' : title;

  Collection copyWith({
    String? title,
    String? description,
    List<CollectionEntry>? entries,
    List<String>? sharedWith,
    bool? isOwner,
    DateTime? lastChangedAt,
  }) => Collection(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    entries: entries ?? this.entries,
    sharedWith: sharedWith ?? this.sharedWith,
    isOwner: isOwner ?? this.isOwner,
    lastChangedAt: lastChangedAt ?? this.lastChangedAt,
    cover: cover,
  );

  Map<String, Object?> toJson() => {
    idFieldKey: id,
    'title': title,
    'description': description,
    'entries': entries.map((entry) => entry.toJson()).toList(growable: false),
    'shared_with': sharedWith,
    'is_owner': isOwner,
    if (cover case final cover?) 'cover': cover.toJson(),
    lastChangedAtFieldKey: lastChangedAt.toUtc().toIso8601String(),
  };
}
