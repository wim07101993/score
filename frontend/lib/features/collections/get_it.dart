import 'package:get_it/get_it.dart';
import 'package:score/features/collections/behaviours/delete_collection.dart';
import 'package:score/features/collections/behaviours/delete_collection_cover.dart';
import 'package:score/features/collections/behaviours/delete_collection_entry.dart';
import 'package:score/features/collections/behaviours/delete_collection_with_its_scores.dart';
import 'package:score/features/collections/behaviours/get_collection.dart';
import 'package:score/features/collections/behaviours/get_collection_cover.dart';
import 'package:score/features/collections/behaviours/mark_collection_viewed.dart';
import 'package:score/features/collections/behaviours/pick_cover_image.dart';
import 'package:score/features/collections/behaviours/save_collection.dart';
import 'package:score/features/collections/behaviours/save_collection_cover.dart';
import 'package:score/features/collections/behaviours/save_collection_entry.dart';
import 'package:score/features/collections/behaviours/save_collection_entry_view.dart';
import 'package:score/features/collections/behaviours/save_collection_favourite.dart';
import 'package:score/features/collections/behaviours/sync_collection_covers.dart';
import 'package:score/features/collections/behaviours/sync_collections.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/collections/notifiers/is_syncing_collections_notifier.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/collections/storage/viewed_collections_store.dart';
import 'package:score/features/observability/get_it.dart';
import 'package:score/notifiers/get_it.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/databases.dart';

extension CollectionsGetItExtensions on GetIt {
  void registerCollections() {
    registerLazySingletonAsync<CollectionsApi>(
      () async => CollectionsApi(
        clientFactory: await getAsync<ApiClientFactory>(),
      ),
    );

    registerLazySingletonAsync(
      () async =>
          CollectionsDatabase(client: (await getAsync<Databases>()).data),
    );
    registerFactoryAsync<CollectionsChanges>(
      () async =>
          await getAsync<CollectionsDatabase>().then((db) => db.watchAll()),
    );

    registerLazySingletonAsync(
      () async =>
          ViewedCollectionsStore(client: (await getAsync<Databases>()).data),
    );

    registerNotifier(
      () async => CollectionsNotifier(
        collectionsChanges: await getAsync<CollectionsChanges>(),
        viewedCollectionChanges: (await getAsync<ViewedCollectionsStore>())
            .watchAll(),
      ),
    );
    registerFactory(() => MarkCollectionViewed(monitor: get(), store: get()));

    registerLazySingleton(
      () => IsSyncingCollectionsNotifier(),
      dispose: (notifier) => notifier.dispose(),
    );
    registerFactory(
      () => SyncCollections(
        monitor: get(),
        logger: logger('Collections'),
        db: get(),
        api: get(),
        syncDates: get(),
        authNotifier: get(),
        isSyncing: get(),
        covers: get(),
      ),
    );
    registerFactory(
      () => SyncCollectionCovers(
        monitor: get(),
        db: get(),
        covers: get(),
        api: get(),
      ),
    );
    registerFactory(
      () => FetchCollection(monitor: get(), api: get(), db: get()),
    );
    registerFactory(
      () => GetCollection(monitor: get(), db: get(), api: get(), fetch: get()),
    );
    registerFactory(
      () => SaveCollection(monitor: get(), api: get(), db: get()),
    );
    registerFactory(
      () => SaveCollectionEntry(
        monitor: get(),
        api: get(),
        db: get(),
        fetch: get(),
      ),
    );
    registerFactory(
      () => DeleteCollectionEntry(
        monitor: get(),
        api: get(),
        db: get(),
        fetch: get(),
      ),
    );
    registerFactory(
      () => SaveCollectionFavourite(monitor: get(), api: get(), db: get()),
    );
    registerFactory(
      () => SaveCollectionEntryView(
        monitor: get(),
        api: get(),
        db: get(),
        fetch: get(),
      ),
    );
    registerFactory(
      () => DeleteCollection(monitor: get(), api: get(), db: get()),
    );
    registerFactory(
      () => DeleteCollectionWithItsScores(
        monitor: get(),
        api: get(),
        collections: get(),
        scores: get(),
        documents: get(),
      ),
    );
    registerFactory(
      () => GetCollectionCover(monitor: get(), covers: get(), api: get()),
    );
    registerFactory(
      () => SaveCollectionCover(
        monitor: get(),
        api: get(),
        db: get(),
        covers: get(),
      ),
    );
    registerFactory(
      () => DeleteCollectionCover(
        monitor: get(),
        api: get(),
        db: get(),
        covers: get(),
        fetch: get(),
      ),
    );
    registerFactory(() => PickCoverImage(monitor: get()));
  }
}
