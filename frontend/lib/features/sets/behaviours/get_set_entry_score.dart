import 'package:behaviour/behaviour.dart';
import 'package:logging/logging.dart';
import 'package:score/features/scores/behaviours/get_music_xml.dart';
import 'package:score/features/scores/behaviours/get_score.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/sets/behaviours/get_score_snapshot.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart';

/// The score of an entry with the music as the set plays it, whatever became of
/// the score since. What the score is called is what the library calls it.
class GetSetEntryScore({
  super.monitor,
  required final Logger logger,
  required final GetScore getScore,
  required final GetMusicXml getMusicXml,
  required final GetScoreSnapshot getSnapshot,
  required final ScoreDocuments documents,
}) extends Behaviour<GetScoreSnapshotParams, ScoreWithMusicxml?> {
  @override
  String get description => 'get set entry score';

  @override
  Future<ScoreWithMusicxml?> action(
    GetScoreSnapshotParams input,
    BehaviourTrack? track,
  ) async {
    final scoreId = input.entry.scoreId;
    if (scoreId == null) {
      return null;
    }
    final (metadata, musicXml) = await (
      Future.value(getScore.action(scoreId, track)),
      _musicXmlOf(scoreId, input, track),
    ).wait;
    if (metadata == null || musicXml == null) {
      return null;
    }
    return ScoreWithMusicxml(
      metadata: metadata,
      musicxml: musicXml,
      score: const MusicXmlReader().read(musicXml),
    );
  }

  Future<String?> _musicXmlOf(
    String scoreId,
    GetScoreSnapshotParams input,
    BehaviourTrack? track,
  ) async {
    // A set from before the sets kept their music, until the next sync.
    if (input.entry.scoreDigest == null) {
      return await getMusicXml.action(scoreId, track);
    }
    try {
      return await getSnapshot.action(input, track);
    } catch (error, stackTrace) {
      // A score that is a correction off can be played, and one that does not
      // open cannot.
      final inLibrary = await documents.read(scoreId);
      if (inLibrary == null) {
        rethrow;
      }
      logger.warning(
        'the music of entry ${input.entry.id} could not be fetched; the '
        'version of score $scoreId on this device is read instead',
        error,
        stackTrace,
      );
      return inLibrary;
    }
  }
}
