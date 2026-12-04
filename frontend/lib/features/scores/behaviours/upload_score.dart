import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:logging/logging.dart';
import 'package:score/features/scores/behaviours/get_music_xml.dart';
import 'package:score/features/scores/behaviours/get_score.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/score_details.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/storage/server_unreachable_exception.dart';

class UploadScore({
  super.monitor,
  required final Logger logger,
  required final ScoresApi api,
  required final CacheScore cacheScore,
  required final CacheMusicXml cacheMusicXml,
}) extends Behaviour<(String scoreId, String musicXml), void> {
  @override
  String get description => 'uploading a score';

  @override
  Future<void> action(
    (String scoreId, String musicXml) input,
    BehaviourTrack? track,
  ) async {
    final scoreId = input.$1;
    final musicXml = input.$2;
    track?.addAttribute('score', scoreId);

    final local = readScoreDetails(
      scoreId: scoreId,
      musicXml: musicXml,
      lastChangedAt: DateTime.now().toUtc(),
    );
    if (local == null) {
      throw const FormatException('This file is not a MusicXML score.');
    }
    if (!await api.canBeReached()) {
      throw const ServerUnreachableException();
    }

    await api.putScore(scoreId, musicXml);

    Score? stored;
    try {
      stored = await api.getScore(scoreId);
    } catch (error, stackTrace) {
      logger.info(
        'score $scoreId was uploaded but could not be read back, the details '
        'read from the file are kept instead',
        error,
        stackTrace,
      );
    }
    final score = stored ?? local;
    await cacheScore.action(score, track);
    await cacheMusicXml.action((scoreId, musicXml), track);
  }
}
