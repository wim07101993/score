import 'package:score/features/scores/models/creators.dart';
import 'package:score/features/scores/models/movement.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart' show MusicXmlDocument;

Score? readScoreDetails({
  required String scoreId,
  required String musicXml,
  required DateTime lastChangedAt,
}) {
  final score = switch (_parse(musicXml)) {
    final MusicXmlDocument document => document.partwise,
    null => null,
  };
  if (score == null) {
    return null;
  }

  final creators = (score.identification?.creator ?? const [])
      .where((creator) => creator.value.trim().isNotEmpty)
      .toList(growable: false);
  List<String> namesOf(String type) => creators
      .where((creator) => creator.type == type)
      .map((creator) => creator.value)
      .toList(growable: false);

  final copyright = (score.identification?.rights ?? const [])
      .expand((rights) => copyrightLines(rights.value))
      .join('\n');

  final genres =
      (score.identification?.miscellaneous?.miscellaneousField ?? const [])
          .where((field) => field.name == 'genre')
          .map((field) => field.value.trim())
          .where((genre) => genre.isNotEmpty)
          .toSet()
          .toList(growable: false);

  final languages = (score.defaults?.lyricLanguage ?? const [])
      .map((language) => language.xmlLang ?? '')
      .where((language) => language.isNotEmpty)
      .toSet()
      .toList(growable: false);

  return Score(
    id: scoreId,
    lastChangedAt: lastChangedAt,
    work: Work(title: score.work?.workTitle, number: score.work?.workNumber),
    movement: Movement(
      title: score.movementTitle,
      number: score.movementNumber,
    ),
    creators: Creators(
      composers: namesOf('composer'),
      lyricists: namesOf('lyricist'),
    ),
    copyright: copyright,
    genres: genres,
    languages: languages,
    instruments: score.partList.scorePartElements
        .expand((part) => part.scoreInstrumentElements)
        .map((instrument) => instrument.instrumentSound ?? '')
        .where((sound) => sound.isNotEmpty)
        .toList(growable: false),
  );
}

MusicXmlDocument? _parse(String musicXml) {
  try {
    return MusicXmlDocument.parse(musicXml);
  } catch (_) {
    return null;
  }
}
