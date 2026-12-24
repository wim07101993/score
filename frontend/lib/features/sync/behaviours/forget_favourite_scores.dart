import 'package:behaviour/behaviour.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sync/storage/sync_dates_store.dart';

/// Forgets which scores are favourites, and keeps the scores: those are the
/// same for every account, and the favourites are not. The next sync asks for
/// all of the scores again, and with them for whose favourites they are now.
class ForgetFavouriteScores({
  super.monitor,
  required final ScoresDatabase scores,
  required final SyncDatesStore syncDates,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'forget favourite scores';

  @override
  Future<void> action(BehaviourTrack? track) async {
    await syncDates.removeWithIds([SyncScores.key]);
    await scores.putAll([
      for (final score in await scores.getAll())
        if (score.isFavourite) score.copyWith(isFavourite: false),
    ]);
  }
}
