import 'package:behaviour/behaviour.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/storage/server_unreachable_exception.dart';

/// Deletes a score for everybody: on the server first, then on this device,
/// the score and the document kept of it.
///
/// It takes the server. A score is the library everybody reads from, and a
/// delete kept on this device to be sent later would have it gone here and
/// still on every stand, with nobody told whether it went through. Without a
/// network it fails there and then, and nothing is removed.
///
/// The server refuses a score that is still in a set or a collection, with a
/// [ScoreInUseException] saying where; nothing is removed then either.
class DeleteScore({
  super.monitor,
  required final ScoresApi api,
  required final ScoresDatabase db,
  required final ScoreDocuments documents,
}) extends Behaviour<String, void> {
  @override
  String get description => 'deleting a score';

  @override
  Future<void> action(String scoreId, BehaviourTrack? track) async {
    track?.addAttribute('score', scoreId);
    if (!await api.canBeReached()) {
      throw const ServerUnreachableException();
    }
    await api.deleteScore(scoreId);
    await db.remove(scoreId);
    await documents.remove(scoreId);
  }
}
