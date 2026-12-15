import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/behaviours/sync_collections.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sync/storage/sync_dates_store.dart';

class ForgetSetsAndCollections({
  super.monitor,
  required final SetsDatabase sets,
  required final SetPosters posters,
  required final CollectionsDatabase collections,
  required final SyncDatesStore syncDates,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'forgetting the sets and collections';

  @override
  Future<void> action(BehaviourTrack? track) async {
    await syncDates.removeWithIds([SyncSets.key, SyncCollections.key]);
    await sets.clear();
    await posters.clear();
    await collections.clear();
  }
}
