import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/storage/server_unreachable_exception.dart';

/// Deletes a collection and the scores in it, in one request: on the server
/// first, then on this device, the collection and every score the server
/// deleted, with the document kept of it. A score that is also in a set or in
/// another collection is kept by the server, and answered as kept.
///
/// It takes the server, as deleting one score does ([DeleteScore]): the scores
/// are the library everybody reads from, and a delete kept here to be sent
/// later would have them gone on this device and still on every stand. Without
/// a network it fails there and then, and nothing is removed.
class DeleteCollectionWithItsScores({
  super.monitor,
  required final CollectionsApi api,
  required final CollectionsDatabase collections,
  required final ScoresDatabase scores,
  required final ScoreDocuments documents,
}) extends Behaviour<String, ({List<String> deleted, List<String> kept})> {
  @override
  String get description => 'delete collection with its scores';

  @override
  Future<({List<String> deleted, List<String> kept})> action(
    String collectionId,
    BehaviourTrack? track,
  ) async {
    track?.addAttribute('collection', collectionId);
    if (!await api.canBeReached()) {
      throw const ServerUnreachableException();
    }
    final result = await api.deleteCollectionWithItsScores(collectionId);
    await collections.remove(collectionId);
    for (final scoreId in result.deleted) {
      await scores.remove(scoreId);
      await documents.remove(scoreId);
    }
    return result;
  }
}
