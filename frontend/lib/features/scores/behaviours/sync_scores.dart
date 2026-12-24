import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/notifiers/is_syncing_scores_notifier.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sync/behaviours/syncer.dart';

class SyncScores({
  super.monitor,
  required super.logger,
  required super.syncDates,
  required super.authNotifier,
  required ScoresDatabase db,
  required ScoresApi api,
  required IsSyncingScoresNotifier isSyncing,
  required final ScoreDocuments documents,
}) extends Syncer<Score> {
  this
    : super(
        db: db,
        api: api,
        syncDateKey: key,
        copyUpdate: (existing, updated) =>
            updated.copyLocalOnlyFields(existing),
        isSyncing: isSyncing,
      );

  static const key = 'scores';

  /// The scores, and then the documents of the ones that are gone. A score the
  /// server says was deleted is taken off this device by the sync itself; the
  /// document kept of it is not, and would otherwise sit on the device for
  /// good, a whole score nobody can open any more.
  ///
  /// It goes by what is still on the device rather than by what this sync was
  /// told, the way the posters of sets that are gone are forgotten: a document
  /// left behind by a sync that stopped half way, or by a score deleted from
  /// here, goes the next time round as well.
  @override
  Future<void> sync() async {
    await super.sync();
    final kept = await documents.ids();
    if (kept.isEmpty) {
      return;
    }
    final stillThere = {
      for (final score in await db.getElementsWithIds(kept)) score.id,
    };
    for (final scoreId in kept) {
      if (!stillThere.contains(scoreId)) {
        await documents.remove(scoreId);
      }
    }
  }
}
