import 'package:score/features/scores/instruments.dart';
import 'package:score/features/scores/models/creators.dart';
import 'package:score/features/scores/models/movement.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/search.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/helpers/json_map_extensions.dart';
import 'package:score/storage/clients.dart';

class const Score({
  @override required final String id,
  @override required final DateTime lastChangedAt,
  final Work? work,
  final Movement? movement,
  final Creators creators = const Creators(),
  final List<String> languages = const [],
  final List<String> instruments = const [],
  final List<String> tags = const [],

  /// Whose rights the score is under: what the rights in its document say, a
  /// line for each (see [copyrightLines]), and empty when they say nothing.
  final String copyright = '',

  /// The genres its document says it is.
  final List<String> genres = const [],

  /// Whether it is a favourite of whoever is signed in. It is theirs alone.
  final bool isFavourite = false,

  /// When the document this device holds was last changed, by the server's
  /// clock: the [lastChangedAt] the score had when the document was fetched.
  ///
  /// A score that changed since has a document on the server this device does
  /// not have — it was uploaded again, or what it says about itself was
  /// corrected — and the server's moments are compared with the server's
  /// moments rather than with this device's clock, which may be anything.
  /// Only this device knows it, so a sync leaves it alone.
  final DateTime? fileLastChangedAt,
  final DateTime? lastViewedAt,
}) implements SyncableModel {
  factory fromJson(Map json) {
    return Score(
      id: json.get(idFieldKey) ?? (throw Exception('no id provided for score')),
      work: json.getObject('work', Work.fromJson),
      movement: json.getObject('movement', Movement.fromJson),
      creators:
          json.getObject('creators', Creators.fromJson) ?? const Creators(),
      languages: json.getList('languages'),
      instruments: json.getList('instruments'),
      lastChangedAt:
          json.get(Score.lastChangedAtFieldKey, parser: DateTime.tryParse) ??
          Score.defaultLastChangedAt,
      tags: json.getList('tags'),
      copyright: json.get('copyright') ?? '',
      genres: json.getList('genres'),
      isFavourite: json.get<bool>('is_favourite') ?? false,
      fileLastChangedAt: json.get(
        'file_last_changed_at',
        parser: DateTime.tryParse,
      ),
      lastViewedAt: json.get('last_viewed_at', parser: DateTime.tryParse),
    );
  }

  static const String lastChangedAtFieldKey = 'last_changed_at';
  static const String idFieldKey = 'id';

  static const String mediaType = 'application/vnd.recordare.musicxml';

  static final DateTime defaultLastChangedAt = beginningOfTime;

  String get title {
    final named = (work?.title ?? '').trim().isNotEmpty
        ? work!.title!
        : (movement?.title ?? '');
    return named.trim().isEmpty ? 'Untitled score' : named.trim();
  }

  /// Whether the document this device holds is the one the server holds, as
  /// far as this device knows. A document it cannot say that about is fetched
  /// again when there is a network, and read as it is when there is none.
  bool get fileIsUpToDate {
    final fileLastChangedAt = this.fileLastChangedAt;
    return fileLastChangedAt != null &&
        !lastChangedAt.isAfter(fileLastChangedAt);
  }

  List<String> get creatorNames => [
    ...creators.composers,
    ...creators.lyricists,
  ];

  String get searchText => _searchTexts[this] ??= [
    title,
    ...creatorNames,
    ...genres,
    ...tags,
    ...instruments,
    ...instruments.map(instrumentName),
  ].map(forSearch).join(' ');

  static final _searchTexts = Expando<String>('Score.searchText');

  /// Whether every word of [query] is in what there is to search of the score,
  /// or in [otherTitle], which it goes by where it is listed.
  bool matches(String query, {String? otherTitle}) =>
      matchesWords(searchWords(query), otherTitle: otherTitle);

  bool matchesWords(List<String> words, {String? otherTitle}) {
    final text = otherTitle == null
        ? searchText
        : '${forSearch(otherTitle)} $searchText';
    return words.every(text.contains);
  }

  Score copyLocalOnlyFields(Score existing) => copyWith(
    fileLastChangedAt: existing.fileLastChangedAt,
    lastViewedAt: existing.lastViewedAt,
  );

  Score copyWith({
    bool? isFavourite,
    DateTime? fileLastChangedAt,
    DateTime? lastViewedAt,
  }) => Score(
    id: id,
    work: work,
    movement: movement,
    creators: creators,
    languages: languages,
    instruments: instruments,
    lastChangedAt: lastChangedAt,
    tags: tags,
    copyright: copyright,
    genres: genres,
    isFavourite: isFavourite ?? this.isFavourite,
    fileLastChangedAt: fileLastChangedAt ?? this.fileLastChangedAt,
    lastViewedAt: lastViewedAt ?? this.lastViewedAt,
  );

  Map<String, Object?> toJson() => {
    Score.idFieldKey: id,
    'work': work?.toJson(),
    'movement': movement?.toJson(),
    'creators': creators.toJson(),
    'languages': languages,
    'instruments': instruments,
    Score.lastChangedAtFieldKey: lastChangedAt.toUtc().toIso8601String(),
    'tags': tags,
    'copyright': copyright,
    'genres': genres,
    'is_favourite': isFavourite,
    'file_last_changed_at': fileLastChangedAt?.toUtc().toIso8601String(),
    'last_viewed_at': lastViewedAt?.toUtc().toIso8601String(),
  };
}

/// A copyright as the lines it is written in, each without the space around
/// it, and without the blank ones: a rights element in the document for each.
/// It is how the server reads and writes a copyright, so a copyright tidied
/// this way is the one it hands back.
List<String> copyrightLines(String text) => text
    .split('\n')
    .map((line) => line.trim())
    .where((line) => line.isNotEmpty)
    .toList(growable: false);
