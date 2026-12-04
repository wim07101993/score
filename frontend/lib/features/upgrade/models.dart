import 'package:score/helpers/json_map_extensions.dart';

class const OwedChange({
  required final String kind,
  required final String id,
  final bool deleted = false,
  final Map<String, Object?>? write,
  final List<String> entryDeletes = const [],
  final List<Map<String, Object?>> entryWrites = const [],
  final List<Map<String, Object?>> views = const [],
}) {
  factory OwedChange.fromJson(Map json) {
    return OwedChange(
      kind: '${json['kind']}',
      id: '${json['id']}',
      deleted: json.get<bool>('deleted') ?? false,
      write: (json['write'] as Map?)?.cast<String, Object?>(),
      entryDeletes: json.getList('entry_deletes'),
      entryWrites: json
          .getList<Map>('entry_writes')
          .map((write) => write.cast<String, Object?>())
          .toList(growable: false),
      views: json
          .getList<Map>('views')
          .map((view) => view.cast<String, Object?>())
          .toList(growable: false),
    );
  }

  static const sets = 'sets';
  static const collections = 'collections';

  String get key => '$kind/$id';

  bool get isSettled =>
      !deleted &&
      write == null &&
      entryDeletes.isEmpty &&
      entryWrites.isEmpty &&
      views.isEmpty;

  OwedChange withoutWrite() => OwedChange(
    kind: kind,
    id: id,
    entryDeletes: entryDeletes,
    entryWrites: entryWrites,
    views: views,
  );

  OwedChange withoutEntryDelete(String entryId) => OwedChange(
    kind: kind,
    id: id,
    write: write,
    entryDeletes: entryDeletes
        .where((id) => id != entryId)
        .toList(growable: false),
    entryWrites: entryWrites,
    views: views,
  );

  OwedChange withoutEntryWrite(Map<String, Object?> entryWrite) => OwedChange(
    kind: kind,
    id: id,
    write: write,
    entryDeletes: entryDeletes,
    entryWrites: entryWrites
        .where((written) => !identical(written, entryWrite))
        .toList(growable: false),
    views: views,
  );

  OwedChange withoutView(Map<String, Object?> view) => OwedChange(
    kind: kind,
    id: id,
    write: write,
    entryDeletes: entryDeletes,
    entryWrites: entryWrites,
    views: views
        .where((owed) => !identical(owed, view))
        .toList(growable: false),
  );

  Map<String, Object?> toJson() => {
    'kind': kind,
    'id': id,
    'deleted': deleted,
    'write': write,
    'entry_deletes': entryDeletes,
    'entry_writes': entryWrites,
    'views': views,
  };
}
