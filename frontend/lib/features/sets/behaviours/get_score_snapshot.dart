import 'package:behaviour/behaviour.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/score_snapshots.dart';
import 'package:score/features/sets/storage/sets_api.dart';

class const GetScoreSnapshotParams({
  required final String setId,
  required final SetEntry entry,
});

/// The music of an entry as its set plays it: the one on this device, and
/// otherwise the server's, which is kept for the next time.
class GetScoreSnapshot({
  super.monitor,
  required final ScoreSnapshots snapshots,
  required final ScoreDocuments documents,
  required final SetsApi api,
}) extends Behaviour<GetScoreSnapshotParams, String?> {
  @override
  String get description => 'get score snapshot';

  @override
  Future<String?> action(
    GetScoreSnapshotParams input,
    BehaviourTrack? track,
  ) async {
    final SetEntry(:id, :scoreId, :scoreDigest) = input.entry;
    if (scoreId == null || scoreDigest == null) {
      return null;
    }
    final kept = await snapshots.read(scoreDigest);
    if (kept != null) {
      return kept;
    }
    // As long as nobody changed the score, it is the document of the score
    // itself, which can be on this device already.
    final inLibrary = await documents.read(scoreId);
    final musicXml =
        inLibrary != null && ScoreSnapshots.digestOf(inLibrary) == scoreDigest
        ? inLibrary
        : await api.getEntryScore(input.setId, id);
    if (musicXml != null) {
      await snapshots.write(musicXml);
    }
    return musicXml;
  }
}
