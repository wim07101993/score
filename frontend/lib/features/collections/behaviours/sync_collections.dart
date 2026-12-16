import 'package:score/features/collections/behaviours/sync_collection_covers.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/notifiers/is_syncing_collections_notifier.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/sync/behaviours/syncer.dart';

class SyncCollections({
  super.monitor,
  required super.logger,
  required super.syncDates,
  required super.authNotifier,
  required CollectionsDatabase db,
  required CollectionsApi api,
  required IsSyncingCollectionsNotifier isSyncing,
  required final SyncCollectionCovers covers,
}) extends Syncer<Collection> {
  this
    : super(
        db: db,
        api: api,
        syncDateKey: key,
        copyUpdate: (existing, updated) => updated,
        isSyncing: isSyncing,
      );

  static const key = 'collections';

  /// The covers follow the collections, once they are in. A cover that could
  /// not be fetched is not a sync that failed: the collection is here, and the
  /// next sync asks for the cover again.
  @override
  Future<void> sync() async {
    await super.sync();
    await covers();
  }
}
