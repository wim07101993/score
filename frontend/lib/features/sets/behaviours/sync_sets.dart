import 'package:score/features/sets/behaviours/send_unsent_annotations.dart';
import 'package:score/features/sets/behaviours/sync_score_snapshots.dart';
import 'package:score/features/sets/behaviours/sync_set_posters.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/is_syncing_sets_notifier.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sync/behaviours/syncer.dart';

class SyncSets({
  super.monitor,
  required super.logger,
  required super.syncDates,
  required super.authNotifier,
  required SetsDatabase db,
  required SetsApi api,
  required IsSyncingSetsNotifier isSyncing,
  required final SyncSetPosters syncPosters,
  required final SyncScoreSnapshots syncScoreSnapshots,
  required final SendUnsentAnnotations sendUnsentAnnotations,
}) extends Syncer<ScoreSet> {
  this
    : super(
        db: db,
        api: api,
        syncDateKey: key,
        copyUpdate: (existing, updated) => updated,
        isSyncing: isSyncing,
      );

  /// Not `sets`, which it was before the sets said which version of a score they
  /// play: under another name every set is fetched once more, to learn that.
  static const key = 'sets_with_snapshots';

  /// The sets, then what was drawn on them, and then the music and the posters,
  /// which are fetched once the sets that name them are in. One that does not
  /// come in does not make the sync of the sets fail: it says so in the log, and
  /// is asked for again next time.
  @override
  Future<void> sync() async {
    await super.sync();
    await sendUnsentAnnotations();
    await syncScoreSnapshots();
    await syncPosters();
  }
}
