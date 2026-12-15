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
  final SetPoster? poster,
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
      poster: json.getObject('poster', SetPoster.fromJson),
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
    poster: poster,
    lastChangedAt: lastChangedAt ?? this.lastChangedAt,
  );

  /// The same set with another poster up, or none at all for `null` — which
  /// [copyWith] cannot say, since to it `null` is leaving the poster alone.
  ScoreSet withPoster(SetPoster? poster) => ScoreSet(
    id: id,
    title: title,
    description: description,
    entries: entries,
    sharedWith: sharedWith,
    isOwner: isOwner,
    poster: poster,
    lastChangedAt: lastChangedAt,
  );

  Map<String, Object?> toJson() => {
    idFieldKey: id,
    'title': title,
    'description': description,
    'entries': entries.map((entry) => entry.toJson()).toList(growable: false),
    'shared_with': sharedWith,
    'is_owner': isOwner,
    'poster': poster?.toJson(),
    lastChangedAtFieldKey: lastChangedAt.toUtc().toIso8601String(),
  };
}

/// What a set says about the poster of the gig: what kind of picture it is,
/// its shape, and the digest that names the picture.
///
/// The picture itself is not here. It is kept on the device on its own, under
/// its digest, and fetched only when a set names a digest the device has not
/// kept — which is once per poster rather than once per sync.
class const SetPoster({
  required final String mediaType,
  required final int width,
  required final int height,
  required final String digest,
}) {
  factory fromJson(Map json) {
    return SetPoster(
      mediaType: json.get<String>('media_type') ?? '',
      width: json.get<int>('width') ?? 0,
      height: json.get<int>('height') ?? 0,
      digest: json.get<String>('digest') ?? '',
    );
  }

  /// The kinds of picture the server takes as a poster.
  static const mediaTypes = ['image/jpeg', 'image/png', 'image/webp'];

  /// The extensions the file picker offers, for the kinds in [mediaTypes].
  static const extensions = ['jpg', 'jpeg', 'png', 'webp'];

  /// How wide the poster is for how high it is. A poster the server has not
  /// said the shape of is taken to be the shape posters usually are: an A-size
  /// sheet, upright.
  double get aspectRatio =>
      width > 0 && height > 0 ? width / height : 1 / 1.4142;

  Map<String, Object?> toJson() => {
    'media_type': mediaType,
    'width': width,
    'height': height,
    'digest': digest,
  };
}

/// The kind of picture [picture] is, by what is in it rather than what it is
/// called: one of [SetPoster.mediaTypes], or `null` for anything else.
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
  required final String description,
  required final int transposition,
  final ScoreViewSettings view = const ScoreViewSettings.defaultView(),
}) {
  factory fromJson(Map json) {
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
