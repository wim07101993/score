import 'package:get_it/get_it.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/storage/data_owner_store.dart';
import 'package:score/features/collections/behaviours/sync_collections.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/storage/score_snapshots.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sync/behaviours/forget_favourite_scores.dart';
import 'package:score/features/sync/behaviours/forget_sets_and_collections.dart';
import 'package:score/features/sync/behaviours/switch_data_owner.dart';
import 'package:score/features/sync/notifiers/is_syncing_notifier.dart';
import 'package:score/features/sync/storage/sync_dates_store.dart';
import 'package:score/features/sync/sync_engine.dart';
import 'package:score/features/upgrade/storage/owed_changes_store.dart';
import 'package:score/storage/databases.dart';

extension SyncGetItExtensions on GetIt {
  void registerSync() {
    registerLazySingletonAsync(
      () async => SyncDatesStore(client: (await getAsync<Databases>()).data),
    );
    registerLazySingleton(
      () => IsSyncingNotifier(),
      dispose: (notifier) => notifier.dispose(),
    );
    registerFactory(
      () => ForgetFavouriteScores(
        monitor: get(),
        scores: get(),
        syncDates: get(),
      ),
    );
    registerFactory(
      () => ForgetSetsAndCollections(
        monitor: get(),
        sets: get(),
        viewedSets: get(),
        posters: get(),
        collections: get(),
        viewedCollections: get(),
        covers: get(),
        syncDates: get(),
      ),
    );
    registerFactory(
      () => SwitchDataOwner(
        monitor: get(),
        owners: get(),
        forget: get(),
        forgetFavouriteScores: get(),
      ),
    );
    registerLazySingletonAsync(
      () async {
        await Future.wait([
          getAsync<OwedChangesStore>(),
          getAsync<SetsApi>(),
          getAsync<CollectionsApi>(),
          getAsync<DataOwnerStore>(),
          getAsync<SetsDatabase>(),
          getAsync<SetPosters>(),
          getAsync<ScoreSnapshots>(),
          getAsync<ScoreDocuments>(),
          getAsync<ScoresDatabase>(),
          getAsync<CollectionsDatabase>(),
          getAsync<SyncDatesStore>(),
        ]);
        return SyncEngine(
          userInfo: await getAsync<AuthNotifier>(),
          switchDataOwner: get(),
          sendOwedChanges: get(),
          isSyncing: get<IsSyncingNotifier>(),
          syncers: () => [
            get<SyncScores>(),
            get<SyncSets>(),
            get<SyncCollections>(),
          ],
        );
      },
      dispose: (engine) => engine.dispose(),
    );
  }
}
