import 'package:flutter/foundation.dart';
import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/helpers/json_map_extensions.dart';

/// What a player drew and erased on an entry of a set since the server last
/// heard of it.
///
/// It is what changed rather than all there is, so that it can be added to what
/// the server has by the time it is sent: what was drawn on another device in
/// the meantime stays.
@immutable
class const UnsentAnnotations({
  required final String setId,
  required final String entryId,

  /// The score it was drawn on. On another one it means nothing.
  required final String? scoreId,
  required final List<Stroke> added,
  required final List<Stroke> erased,
}) {
  factory fromJson(Map json) => UnsentAnnotations(
    setId: json.get<String>('set_id') ?? '',
    entryId: json.get<String>('entry_id') ?? '',
    scoreId: json.get<String>('score_id'),
    added: json
        .getList<Map>('added')
        .map(Stroke.fromJson)
        .toList(growable: false),
    erased: json
        .getList<Map>('erased')
        .map(Stroke.fromJson)
        .toList(growable: false),
  );

  Map<String, Object?> toJson() => {
    'set_id': setId,
    'entry_id': entryId,
    'score_id': scoreId,
    'added': added.map((stroke) => stroke.toJson()).toList(growable: false),
    'erased': erased.map((stroke) => stroke.toJson()).toList(growable: false),
  };

  /// [strokes] with what was drawn and without what was erased. Doing it again
  /// changes nothing.
  List<Stroke> applyTo(List<Stroke> strokes) {
    final gone = erased.toSet();
    final there = strokes.toSet();
    return [
      for (final stroke in strokes)
        if (!gone.contains(stroke)) stroke,
      for (final stroke in added)
        if (!there.contains(stroke)) stroke,
    ];
  }

  /// This and then [next], as one.
  UnsentAnnotations followedBy(UnsentAnnotations next) {
    final erasedNext = next.erased.toSet();
    final addedNext = next.added.toSet();
    return UnsentAnnotations(
      setId: setId,
      entryId: entryId,
      scoreId: scoreId,
      added: [
        for (final stroke in added)
          if (!erasedNext.contains(stroke) && !addedNext.contains(stroke))
            stroke,
        ...next.added,
      ],
      // Also what was only added here: it can be on its way to the server.
      erased: [
        for (final stroke in erased)
          if (!addedNext.contains(stroke) && !erasedNext.contains(stroke))
            stroke,
        ...next.erased,
      ],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is UnsentAnnotations &&
      other.setId == setId &&
      other.entryId == entryId &&
      other.scoreId == scoreId &&
      listEquals(other.added, added) &&
      listEquals(other.erased, erased);

  @override
  int get hashCode => Object.hash(
    setId,
    entryId,
    scoreId,
    Object.hashAll(added),
    Object.hashAll(erased),
  );
}
