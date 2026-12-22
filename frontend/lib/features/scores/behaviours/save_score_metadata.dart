import 'package:behaviour/behaviour.dart';
import 'package:logging/logging.dart';
import 'package:score/features/scores/behaviours/get_music_xml.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_metadata.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/storage/server_unreachable_exception.dart';

/// [metadata] is what the score should say, and [before] what this device
/// knew it to say when the correction was made: what was last written, or what
/// the score said when it was opened. Only what differs between the two is
/// written.
class const SaveScoreMetadataParams({
  required final String scoreId,
  required final ScoreMetadata metadata,
  required final ScoreMetadata before,
});

/// Corrects what a score says about itself.
///
/// It is written to the server first and kept on the device once the server
/// has taken it, the way an upload is: the server is what writes it into the
/// document, so there is nothing this device could keep in the meantime that
/// would be the score. Without a network it fails there and then, and what was
/// typed stays where it was typed, to be sent again.
///
/// The document changed with it, so it is fetched again straight away, while
/// there is a network to fetch it with: a device that kept the one it had
/// would print the old title on the music it draws and downloads. Should that
/// fetch fail, the score is kept as the server answered it and the document as
/// it was, and the document is fetched again when the score is next opened —
/// the score says it changed after the document did.
class SaveScoreMetadata({
  super.monitor,
  required final Logger logger,
  required final ScoresApi api,
  required final ScoresDatabase db,
  required final CacheMusicXml cacheMusicXml,
}) extends Behaviour<SaveScoreMetadataParams, Score> {
  @override
  String get description => 'save score metadata';

  @override
  Future<Score> action(
    SaveScoreMetadataParams input,
    BehaviourTrack? track,
  ) async {
    final scoreId = input.scoreId;
    track?.addAttribute('score', scoreId);

    if (!await api.canBeReached()) {
      throw const ServerUnreachableException();
    }

    final saved = await api.putScoreMetadata(
      scoreId,
      input.metadata,
      before: input.before,
    );

    DateTime? fileLastChangedAt;
    try {
      final musicXml = await api.getScoreMusicXml(scoreId);
      if (musicXml != null) {
        await cacheMusicXml.action((scoreId, musicXml), track);
        fileLastChangedAt = saved.lastChangedAt;
      }
    } catch (error, stackTrace) {
      logger.info(
        'the metadata of score $scoreId was corrected, but its document could '
        'not be fetched again; it is fetched when the score is next opened',
        error,
        stackTrace,
      );
    }

    // The document is written before the score: a page that sees the score
    // change opens it again, and should find the document that goes with it.
    await db.update(
      scoreId,
      (existing) =>
          (existing == null ? saved : saved.copyLocalOnlyFields(existing))
              .copyWith(fileLastChangedAt: fileLastChangedAt),
    );
    return saved;
  }
}
