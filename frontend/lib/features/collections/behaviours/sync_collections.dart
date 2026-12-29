import 'package:score/features/collections/behaviours/sync_collection_covers.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/notifiers/is_syncing_collections_notifier.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/sync/behaviours/syncer.dart';
import 'package:sembast/sembast.dart';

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

  final CollectionsDatabase _stored = db;

  /// The covers follow the collections, once they are in. A cover that could
  /// not be fetched is not a sync that failed: the collection is here, and the
  /// next sync asks for the cover again.
  ///
  /// The versions from before the entries had titles leave them out of what
  /// they store, and one may still be running in another tab. A collection
  /// that has not changed since is not asked for again, so everything is.
  @override
  Future<void> sync() async {
    final records = await _stored.store.find(_stored.client);
    final leavesOutTitles = records
        .expand((record) => record.value['entries'] as List? ?? const [])
        .any((entry) => entry is Map && !entry.containsKey('title'));
    if (leavesOutTitles) {
      await syncDates.removeWithIds([key]);
    }
    await super.sync();
    await covers();
  }
}
