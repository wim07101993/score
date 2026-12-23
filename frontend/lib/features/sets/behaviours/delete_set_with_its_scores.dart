import 'package:behaviour/behaviour.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/storage/server_unreachable_exception.dart';

/// Deletes a set and the scores in it, in one request: on the server first,
/// then on this device, the set with its poster, and every score the server
/// deleted, with the document kept of it. A score that is also in another set
/// or in a collection is kept by the server, and answered as kept.
///
/// It takes the server, as deleting one score does ([DeleteScore]): the scores
/// are the library everybody reads from, and a delete kept here to be sent
/// later would have them gone on this device and still on every stand. Without
/// a network it fails there and then, and nothing is removed.
class DeleteSetWithItsScores({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase sets,
  required final SetPosters posters,
  required final ScoresDatabase scores,
  required final ScoreDocuments documents,
}) extends Behaviour<String, ({List<String> deleted, List<String> kept})> {
  @override
  String get description => 'delete set with its scores';

  @override
  Future<({List<String> deleted, List<String> kept})> action(
    String setId,
    BehaviourTrack? track,
  ) async {
    track?.addAttribute('set', setId);
    if (!await api.canBeReached()) {
      throw const ServerUnreachableException();
    }
    final result = await api.deleteSetWithItsScores(setId);
    await sets.remove(setId);
    await posters.remove(setId);
    for (final scoreId in result.deleted) {
      await scores.remove(scoreId);
      await documents.remove(scoreId);
    }
    return result;
  }
}
