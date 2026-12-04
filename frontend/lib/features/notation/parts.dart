import 'package:songbird_musicxml/songbird_musicxml.dart';
import 'package:songbird_score/songbird_score.dart';

Score parseMusicXml(String musicXml) => const MusicXmlReader().read(musicXml);

class const ScorePartRef({
  required final String id,

  required final String name,
}) {
  @override
  String toString() => 'ScorePartRef($id, $name)';
}

List<ScorePartRef> readParts(Score score) {
  final parts = <ScorePartRef>[];
  final taken = <String>{};

  for (var index = 0; index < score.parts.length; index++) {
    final part = score.parts[index];

    var id = part.id.trim();
    if (id.isEmpty || taken.contains(id)) {
      var fallback = index;
      do {
        id = 'part-${fallback++}';
      } while (taken.contains(id));
    }
    taken.add(id);

    final name = part.name.trim();
    parts.add(
      ScorePartRef(id: id, name: name.isEmpty ? 'Part ${index + 1}' : name),
    );
  }

  return parts;
}
