import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/scores/search.dart';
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

  /// Whether whoever is signed in may change it: it is theirs, or it is shared
  /// with them. Everybody can read it.
  required final bool canEdit,
  final bool hasCover = false,

  /// Whether it is a favourite of whoever is signed in. It is theirs alone.
  final bool isFavourite = false,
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
      // One kept from before it could be shared to change says only this.
      canEdit: json.get<bool>('can_edit') ?? json.get<bool>('is_owner') ?? true,
      hasCover: json.get<bool>('has_cover') ?? false,
      isFavourite: json.get<bool>('is_favourite') ?? false,
      lastChangedAt:
          json.get(lastChangedAtFieldKey, parser: DateTime.tryParse) ??
          beginningOfTime,
    );
  }

  static const String lastChangedAtFieldKey = 'last_changed_at';
  static const String idFieldKey = 'id';

  String get displayTitle =>
      title.trim().isEmpty ? 'Untitled collection' : title;

  /// Whether every word of [query] is in the title or the description,
  /// whatever their case or accents, as a score is searched.
  bool matches(String query) {
    final text = forSearch('$displayTitle $description');
    return searchWords(query).every(text.contains);
  }

  Collection copyWith({
    String? title,
    String? description,
    List<CollectionEntry>? entries,
    List<String>? sharedWith,
    bool? isOwner,
    bool? canEdit,
    DateTime? lastChangedAt,
    bool? hasCover,
    bool? isFavourite,
  }) => Collection(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    entries: entries ?? this.entries,
    sharedWith: sharedWith ?? this.sharedWith,
    isOwner: isOwner ?? this.isOwner,
    canEdit: canEdit ?? this.canEdit,
    lastChangedAt: lastChangedAt ?? this.lastChangedAt,
    hasCover: hasCover ?? this.hasCover,
    isFavourite: isFavourite ?? this.isFavourite,
  );

  Map<String, Object?> toJson() => {
    idFieldKey: id,
    'title': title,
    'description': description,
    'entries': entries.map((entry) => entry.toJson()).toList(growable: false),
    'shared_with': sharedWith,
    'is_owner': isOwner,
    'can_edit': canEdit,
    'has_cover': hasCover,
    'is_favourite': isFavourite,
    lastChangedAtFieldKey: lastChangedAt.toUtc().toIso8601String(),
  };
}
