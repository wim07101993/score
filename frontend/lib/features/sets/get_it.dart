import 'package:get_it/get_it.dart';
import 'package:score/features/observability/get_it.dart';
import 'package:score/features/sets/behaviours/delete_set.dart';
import 'package:score/features/sets/behaviours/delete_set_entry.dart';
import 'package:score/features/sets/behaviours/delete_set_poster.dart';
import 'package:score/features/sets/behaviours/delete_set_with_its_scores.dart';
import 'package:score/features/sets/behaviours/get_score_snapshot.dart';
import 'package:score/features/sets/behaviours/get_set.dart';
import 'package:score/features/sets/behaviours/get_set_entry_score.dart';
import 'package:score/features/sets/behaviours/get_set_poster.dart';
import 'package:score/features/sets/behaviours/mark_set_viewed.dart';
import 'package:score/features/sets/behaviours/pick_poster_image.dart';
import 'package:score/features/sets/behaviours/refresh_set_poster.dart';
import 'package:score/features/sets/behaviours/save_set.dart';
import 'package:score/features/sets/behaviours/save_set_entry.dart';
import 'package:score/features/sets/behaviours/save_set_entry_annotations.dart';
import 'package:score/features/sets/behaviours/save_set_entry_view.dart';
import 'package:score/features/sets/behaviours/save_set_favourite.dart';
import 'package:score/features/sets/behaviours/save_set_poster.dart';
import 'package:score/features/sets/behaviours/send_unsent_annotations.dart';
import 'package:score/features/sets/behaviours/sync_score_snapshots.dart';
import 'package:score/features/sets/behaviours/sync_set_posters.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/behaviours/update_set_entry_score.dart';
import 'package:score/features/sets/notifiers/is_syncing_sets_notifier.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/features/sets/storage/score_snapshots.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sets/storage/viewed_sets_store.dart';
import 'package:score/notifiers/get_it.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/databases.dart';

extension SetsGetItExtensions on GetIt {
  void registerSets() {
    registerLazySingletonAsync<SetsApi>(
      () async => SetsApi(clientFactory: await getAsync<ApiClientFactory>()),
    );

    registerLazySingletonAsync(
      () async => SetsDatabase(client: (await getAsync<Databases>()).data),
    );

    registerLazySingletonAsync(() => SetPosters.open());
    registerLazySingletonAsync(() => ScoreSnapshots.open());

    registerFactoryAsync<SetChanges>(
      () async => await getAsync<SetsDatabase>().then((db) => db.watchAll()),
    );

    registerLazySingletonAsync(
      () async => ViewedSetsStore(client: (await getAsync<Databases>()).data),
    );

    registerNotifier(
      () async => SetsNotifier(
        setChanges: await getAsync<SetChanges>(),
        viewedSetChanges: (await getAsync<ViewedSetsStore>()).watchAll(),
      ),
    );
    registerFactory(() => MarkSetViewed(monitor: get(), store: get()));

    registerLazySingleton(
      () => IsSyncingSetsNotifier(),
      dispose: (notifier) => notifier.dispose(),
    );
    registerFactory(
      () => SyncSets(
        monitor: get(),
        logger: logger('Sets'),
        db: get(),
        api: get(),
        syncDates: get(),
        authNotifier: get(),
        isSyncing: get(),
        syncPosters: get(),
        syncScoreSnapshots: get(),
        sendUnsentAnnotations: get(),
      ),
    );
    registerFactory(
      () => SyncSetPosters(
        monitor: get(),
        logger: logger('Sets'),
        db: get(),
        posters: get(),
        refresh: get(),
      ),
    );
    registerFactory(
      () => SyncScoreSnapshots(
        monitor: get(),
        logger: logger('Sets'),
        db: get(),
        snapshots: get(),
        getSnapshot: get(),
      ),
    );
    registerFactory(
      () => GetScoreSnapshot(
        monitor: get(),
        snapshots: get(),
        documents: get(),
        api: get(),
      ),
    );
    registerFactory(
      () => GetSetEntryScore(
        monitor: get(),
        logger: logger('Sets'),
        getScore: get(),
        getMusicXml: get(),
        getSnapshot: get(),
        documents: get(),
      ),
    );
    registerFactory(
      () => UpdateSetEntryScore(monitor: get(), api: get(), db: get()),
    );
    registerFactory(() => FetchSet(monitor: get(), api: get(), db: get()));
    registerFactory(
      () => GetSet(monitor: get(), db: get(), api: get(), fetch: get()),
    );
    registerFactory(() => SaveSet(monitor: get(), api: get(), db: get()));
    registerFactory(
      () => SaveSetEntry(
        monitor: get(),
        api: get(),
        db: get(),
        fetch: get(),
      ),
    );
    registerFactory(
      () => DeleteSetEntry(
        monitor: get(),
        api: get(),
        db: get(),
        fetch: get(),
      ),
    );
    registerFactory(
      () => SaveSetEntryView(
        monitor: get(),
        api: get(),
        db: get(),
        fetch: get(),
      ),
    );
    registerFactory(
      () => SaveSetEntryAnnotations(monitor: get(), db: get()),
    );
    registerLazySingleton(
      () => SendUnsentAnnotations(
        monitor: get(),
        api: get(),
        db: get(),
        owners: get(),
        authNotifier: get(),
        logger: logger('Sets'),
      ),
      dispose: (sender) => sender.dispose(),
    );
    registerFactory(
      () => DeleteSet(monitor: get(), api: get(), db: get(), posters: get()),
    );
    registerFactory(
      () => DeleteSetWithItsScores(
        monitor: get(),
        api: get(),
        sets: get(),
        posters: get(),
        scores: get(),
        documents: get(),
      ),
    );
    registerFactory(
      () => GetSetPoster(monitor: get(), posters: get(), refresh: get()),
    );
    registerFactory(
      () => RefreshSetPoster(monitor: get(), posters: get(), api: get()),
    );
    registerFactory(
      () => SaveSetPoster(
        monitor: get(),
        api: get(),
        db: get(),
        posters: get(),
      ),
    );
    registerFactory(
      () => DeleteSetPoster(
        monitor: get(),
        api: get(),
        db: get(),
        posters: get(),
        fetch: get(),
      ),
    );
    registerFactory(
      () => SaveSetFavourite(monitor: get(), api: get(), db: get()),
    );
    registerFactory(() => PickPosterImage(monitor: get()));
  }
}
