import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:logging/logging.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';

/// The document of a score: the one this device holds while it is the one the
/// server holds, and otherwise fetched again.
///
/// A score that changed after its document was fetched — uploaded again, or
/// corrected — has a different document on the server, so a device that kept
/// handing out the one it has would draw last month's notes under this
/// month's title. Without a network the document this device has is still
/// what is read: a score on the stand that is a correction behind is a score
/// that can be played, and one that cannot be opened is not.
class GetMusicXml({
  super.monitor,
  required final Logger logger,
  required final ScoreDocuments files,
  required final ScoresDatabase db,
  required final ScoresApi api,
  required final CacheMusicXml cache,
}) extends Behaviour<String, String?> {
  @override
  String get description => 'reading a score';

  @override
  Future<String?> action(String scoreId, BehaviourTrack? track) async {
    final doc = await files.read(scoreId);
    // Read before anything is fetched: what it says the score was then is what
    // the document fetched below is at least as new as.
    final score = await db.get(scoreId);
    if (doc != null && (score == null || score.fileIsUpToDate)) {
      return doc;
    }

    if (!await api.canBeReached()) {
      return doc;
    }

    final String? musicXml;
    try {
      musicXml = await api.getScoreMusicXml(scoreId);
    } catch (error, stackTrace) {
      if (doc == null) {
        rethrow;
      }
      logger.info(
        'score $scoreId changed since its document was fetched, and it could '
        'not be fetched again; the one on this device is read instead',
        error,
        stackTrace,
      );
      return doc;
    }
    if (musicXml == null) {
      return null;
    }

    unawaited(
      Future(() async {
        await cache((scoreId, musicXml!));
        if (score != null) {
          await db.updateExisting(
            scoreId,
            (existing) =>
                existing.copyWith(fileLastChangedAt: score.lastChangedAt),
          );
        }
      }),
    );
    return musicXml;
  }
}

class CacheMusicXml({
  super.monitor,
  required final ScoreDocuments files,
}) extends Behaviour<(String scoreId, String musicXml), void> {
  @override
  String get description => 'cache musicxml';

  @override
  Future<void> action(
    (String scoreId, String musicXml) input,
    BehaviourTrack? track,
  ) {
    return files.write(input.$1, input.$2);
  }
}
