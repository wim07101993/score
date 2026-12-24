import 'package:flutter/foundation.dart';
import 'package:score/features/scores/models/score.dart';

/// What an editor may say about a score after it was uploaded: what it is
/// called and numbered, who wrote it, what its lyrics are in, its genres, whose
/// rights it is under, and what it is filed under. Everything but the tags is
/// written into the score's document too, by the server.
///
/// What the score is played on is not here. It is read out of the music, and a
/// listing that said otherwise would only disagree with it; it changes with a
/// different document.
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
  final List<String> languages = const [],
  final List<String> tags = const [],
  final String copyright = '',
  final List<String> genres = const [],
}) {
  factory ofScore(Score score) => ScoreMetadata(
    workTitle: score.work?.title ?? '',
    workNumber: score.work?.number ?? '',
    movementTitle: score.movement?.title ?? '',
    movementNumber: score.movement?.number ?? '',
    composers: score.creators.composers,
    lyricists: score.creators.lyricists,
    languages: score.languages,
    tags: score.tags,
    copyright: score.copyright,
    genres: score.genres,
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
      listEquals(other.languages, languages) &&
      listEquals(other.tags, tags) &&
      other.copyright == copyright &&
      listEquals(other.genres, genres);

  @override
  int get hashCode => Object.hash(
    workTitle,
    workNumber,
    movementTitle,
    movementNumber,
    Object.hashAll(composers),
    Object.hashAll(lyricists),
    Object.hashAll(languages),
    Object.hashAll(tags),
    copyright,
    Object.hashAll(genres),
  );

  @override
  String toString() =>
      'ScoreMetadata(work: $workNumber $workTitle, '
      'movement: $movementNumber $movementTitle, composers: $composers, '
      'lyricists: $lyricists, languages: $languages, '
      'copyright: $copyright, genres: $genres, tags: $tags)';
}

final _languageCode = RegExp(r'^[a-zA-Z]{2,3}(-[a-zA-Z0-9]{1,8})*$');

/// Whether [text] is written as the code of a language, such as nl or pt-BR,
/// which is how a document names the languages of its lyrics. The server
/// refuses to add one that is not.
bool isLanguageCode(String text) => _languageCode.hasMatch(text);
