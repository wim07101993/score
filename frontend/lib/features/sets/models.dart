import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/search.dart';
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
  final bool hasPoster = false,

  /// Whether it is a favourite of whoever is signed in. It is theirs alone.
  final bool isFavourite = false,
}) implements SyncableModel {
  factory fromJson(Map json) {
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
      hasPoster: json.get<bool>('has_poster') ?? false,
      isFavourite: json.get<bool>('is_favourite') ?? false,
      lastChangedAt:
          json.get(lastChangedAtFieldKey, parser: DateTime.tryParse) ??
          beginningOfTime,
    );
  }

  static const String lastChangedAtFieldKey = 'last_changed_at';
  static const String idFieldKey = 'id';

  String get displayTitle => title.trim().isEmpty ? 'Untitled set' : title;

  /// Whether every word of [query] is in the title or the description,
  /// whatever their case or accents, as a score is searched.
  bool matches(String query) {
    final text = forSearch('$displayTitle $description');
    return searchWords(query).every(text.contains);
  }

  ScoreSet copyWith({
    String? title,
    String? description,
    List<SetEntry>? entries,
    List<String>? sharedWith,
    bool? isOwner,
    bool? hasPoster,
    bool? isFavourite,
    DateTime? lastChangedAt,
  }) => ScoreSet(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    entries: entries ?? this.entries,
    sharedWith: sharedWith ?? this.sharedWith,
    isOwner: isOwner ?? this.isOwner,
    hasPoster: hasPoster ?? this.hasPoster,
    isFavourite: isFavourite ?? this.isFavourite,
    lastChangedAt: lastChangedAt ?? this.lastChangedAt,
  );

  Map<String, Object?> toJson() => {
    idFieldKey: id,
    'title': title,
    'description': description,
    'entries': entries.map((entry) => entry.toJson()).toList(growable: false),
    'shared_with': sharedWith,
    'is_owner': isOwner,
    'has_poster': hasPoster,
    'is_favourite': isFavourite,
    lastChangedAtFieldKey: lastChangedAt.toUtc().toIso8601String(),
  };
}

/// The kinds of picture the server takes as a poster.
const posterMediaTypes = ['image/jpeg', 'image/png', 'image/webp'];

/// The extensions the file picker offers, for the kinds in [posterMediaTypes].
const posterFileExtensions = ['jpg', 'jpeg', 'png', 'webp'];

/// How wide a poster is drawn for how high, wherever it is laid out: an A-size
/// sheet, upright, which is what a poster usually is. A set says only whether
/// it has one, so the frame a poster is laid out in has this shape whatever the
/// picture turns out to be, and a picture of another shape is cropped to it.
const posterAspectRatio = 1 / 1.4142;

/// The kind of picture [picture] is, by what is in it rather than what it is
/// called: one of [posterMediaTypes], or `null` for anything else.
///
/// It is what a poster is sent to the server as, and the server holds it to
/// the same test. Reading it here means a file that is no picture is turned
/// down on the device, network or not, rather than after it has been sent.
String? posterMediaTypeOf(List<int> picture) {
  bool startsWith(List<int> prefix, [int at = 0]) {
    if (picture.length < at + prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (picture[at + i] != prefix[i]) return false;
    }
    return true;
  }

  if (startsWith(const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (startsWith(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return 'image/png';
  }
  // RIFF, four bytes of length, WEBP.
  if (startsWith('RIFF'.codeUnits) && startsWith('WEBP'.codeUnits, 8)) {
    return 'image/webp';
  }
  return null;
}

String? scoreIdOf(Object? value) {
  if (value == null) return null;
  final id = '$value'.trim();
  return id.isEmpty || id == 'null' ? null : id;
}

class const SetEntry({
  required final String id,
  required final String? scoreId,

  /// Which version of the score the set plays: the SHA-256 of its music.
  final String? scoreDigest,

  /// Whether the library has another version than the set plays.
  final bool hasNewerScore = false,
  required final String description,
  required final int transposition,
  final ScoreViewSettings view = const ScoreViewSettings.defaultView(),

  /// What whoever is signed in pencilled on the music. It is theirs alone.
  final List<Stroke> strokes = const [],
}) {
  factory fromJson(Map json) {
    return SetEntry(
      id: '${json['id']}',
      scoreId: scoreIdOf(json['score_id']),
      scoreDigest: json.get<String>('score_digest'),
      hasNewerScore: json.get<bool>('has_newer_score') ?? false,
      description: json.get<String>('description') ?? '',
      transposition: json.get('transposition', parser: int.tryParse) ?? 0,
      view:
          json.getObject('view', ScoreViewSettings.fromJson) ??
          const ScoreViewSettings.defaultView(),
      strokes:
          json.getObject(
            'annotations',
            (annotations) => annotations
                .getList<Map>('strokes')
                .map(Stroke.fromJson)
                .toList(growable: false),
          ) ??
          const [],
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
    List<Stroke>? strokes,
  }) => SetEntry(
    id: id,
    scoreId: scoreId ?? this.scoreId,
    scoreDigest: scoreDigest,
    hasNewerScore: hasNewerScore,
    description: description ?? this.description,
    transposition: transposition ?? this.transposition,
    view: view ?? this.view,
    strokes: strokes ?? this.strokes,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'score_id': scoreId,
    'score_digest': scoreDigest,
    'has_newer_score': hasNewerScore,
    'description': description,
    'transposition': transposition,
    'view': view.toJson(),
    'annotations': {
      'strokes': strokes
          .map((stroke) => stroke.toJson())
          .toList(growable: false),
    },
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
