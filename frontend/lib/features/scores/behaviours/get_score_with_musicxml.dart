import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:score/features/scores/behaviours/get_music_xml.dart';
import 'package:score/features/scores/behaviours/get_score.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart';
import 'package:songbird_score/songbird_score.dart' as bird;

class const ScoreWithMusicxml({
  required final Score metadata,
  required final String musicxml,
  required final bird.Score score,
});

class GetScoreWithMusicxml({
  required super.monitor,
  required final GetScore getScore,
  required final GetMusicXml getMusicxml,
}) extends Behaviour<String, ScoreWithMusicxml?> {
  @override
  String get description => 'reading a score with its MusicXML';

  @override
  FutureOr<ScoreWithMusicxml?> action(
    String scoreId,
    BehaviourTrack? track,
  ) async {
    final futureScore = getScore.action(scoreId, track);
    final futureMusicxml = getMusicxml.action(scoreId, track);

    final metadata = await futureScore;
    final musicxml = await futureMusicxml;

    if (metadata == null || musicxml == null) {
      return null;
    }

    final parsed = const MusicXmlReader().read(musicxml);

    return ScoreWithMusicxml(
      metadata: metadata,
      score: parsed,
      musicxml: musicxml,
    );
  }
}
