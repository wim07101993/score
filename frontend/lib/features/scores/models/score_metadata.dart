import 'package:flutter/foundation.dart';
import 'package:score/features/scores/models/score.dart';

/// What an editor may say about a score after it was uploaded: what it is
/// called and numbered, who wrote it, its genre, whose rights it is under, and
/// what it is filed under. Everything but the tags is written into the score's document too, by the server.
///
/// What the score is played on and what its lyrics are in are not here. They
/// are read out of the music, and a listing that said otherwise would only
/// disagree with it; they change with a different document.
///
/// It is compared by value, which is how the editor knows whether what is on
/// screen is what was last written.
class const ScoreMetadata({
  final String workTitle = '',
  final String workNumber = '',
  final String movementTitle = '',
  final String movementNumber = '',
  final List<String> composers = const [],
  final List<String> lyricists = const [],
  final List<String> tags = const [],
  final String copyright = '',
  final String genre = '',
}) {
  factory ofScore(Score score) => ScoreMetadata(
    workTitle: score.work?.title ?? '',
    workNumber: score.work?.number ?? '',
    movementTitle: score.movement?.title ?? '',
    movementNumber: score.movement?.number ?? '',
    composers: score.creators.composers,
    lyricists: score.creators.lyricists,
    tags: score.tags,
    copyright: score.copyright,
    genre: score.genre,
  );

  @override
  bool operator ==(Object other) =>
      other is ScoreMetadata &&
      other.workTitle == workTitle &&
      other.workNumber == workNumber &&
      other.movementTitle == movementTitle &&
      other.movementNumber == movementNumber &&
      listEquals(other.composers, composers) &&
      listEquals(other.lyricists, lyricists) &&
      listEquals(other.tags, tags) &&
      other.copyright == copyright &&
      other.genre == genre;

  @override
  int get hashCode => Object.hash(
    workTitle,
    workNumber,
    movementTitle,
    movementNumber,
    Object.hashAll(composers),
    Object.hashAll(lyricists),
    Object.hashAll(tags),
    copyright,
    genre,
  );

  @override
  String toString() =>
      'ScoreMetadata(work: $workNumber $workTitle, '
      'movement: $movementNumber $movementTitle, composers: $composers, '
      'lyricists: $lyricists, copyright: $copyright, genre: $genre, '
      'tags: $tags)';
}
