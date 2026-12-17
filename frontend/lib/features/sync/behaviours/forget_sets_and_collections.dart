import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/behaviours/sync_collections.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/collections/storage/viewed_collections_store.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sets/storage/viewed_sets_store.dart';
import 'package:score/features/sync/storage/sync_dates_store.dart';

class ForgetSetsAndCollections({
  super.monitor,
  required final SetsDatabase sets,
  required final ViewedSetsStore viewedSets,
  required final SetPosters posters,
  required final CollectionsDatabase collections,
  required final ViewedCollectionsStore viewedCollections,
  required final CollectionCovers covers,
  required final SyncDatesStore syncDates,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'forgetting the sets and collections';

  @override
  Future<void> action(BehaviourTrack? track) async {
    await syncDates.removeWithIds([SyncSets.key, SyncCollections.key]);
    await sets.clear();
    await viewedSets.clear();
    await posters.clear();
    await collections.clear();
    await viewedCollections.clear();
    // The covers too: they are pictures of somebody else's collections, and
    // the next sync of the collections would only let go of them if it got
    // as far as running.
    for (final collectionId in await covers.collectionIds()) {
      await covers.remove(collectionId);
    }
  }
}
