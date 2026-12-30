import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:oidc/oidc.dart';
import 'package:score/behaviours/exception_or.dart';
import 'package:score/config.dart';
import 'package:score/features/app_update/get_it.dart';
import 'package:score/features/auth/authentication_exception.dart';
import 'package:score/features/auth/behaviours/authenticate.dart';
import 'package:score/features/auth/get_it.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/storage/data_owner_store.dart';
import 'package:score/features/collections/get_it.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/collections/storage/viewed_collections_store.dart';
import 'package:score/features/observability/get_it.dart';
import 'package:score/features/playback/get_it.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/scores/get_it.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sets/get_it.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/features/sets/storage/score_snapshots.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sets/storage/viewed_sets_store.dart';
import 'package:score/features/settings/get_it.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:score/features/sync/get_it.dart';
import 'package:score/features/sync/storage/sync_dates_store.dart';
import 'package:score/features/sync/sync_engine.dart';
import 'package:score/features/upgrade/behaviours/bring_over_score_documents.dart';
import 'package:score/features/upgrade/behaviours/bring_over_session.dart';
import 'package:score/features/upgrade/behaviours/take_over_owed_changes.dart';
import 'package:score/features/upgrade/get_it.dart';
import 'package:score/features/upgrade/storage/owed_changes_store.dart';
import 'package:score/features/upgrade/storage/previous_version_store.dart';
import 'package:score/router.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/databases.dart';
import 'package:score/widgets/unsaved_changes_guards.dart';

extension GetItExtensions on GetIt {
  void registerDependencies() {
    this
      ..registerLogging()
      ..registerLogStorage()
      ..registerLazySingletonAsync(() => Config.load())
      ..registerLazySingletonAsync(() => Databases.open())
      ..registerLazySingletonAsync(() => ScoreDocuments.open())
      ..registerLazySingletonAsync(() => CollectionCovers.open())
      ..registerLazySingletonAsync(() => KeptSounds.open())
      ..registerLazySingleton<http.Client>(
        () => TimingOutClient(inner: http.Client()),
        dispose: (client) => client.close(),
      )
      ..registerLazySingleton(() => AppRouter())
      ..registerFeatures();
  }

  void registerFeatures() {
    this
      ..registerLazySingleton(() => UnsavedChangesGuards())
      ..registerLazySingletonAsync<ApiClientFactory>(
        () async => ApiClientFactory(
          config: (await getAsync<Config>()).api,
          inner: get(),
          authToken: () async {
            final user = (await get<Authenticate>()(
              const AuthenticateParams(mayAskTheUser: false),
            )).orThrow();
            return user.accessToken ?? (throw const SignInRequired());
          },
        ),
      )
      ..registerSettings()
      ..registerAppUpdate()
      ..registerAuth()
      ..registerScores()
      ..registerSets()
      ..registerCollections()
      ..registerPlayback()
      ..registerUpgrade()
      ..registerSync();
  }

  Future<void> resolveDependencies() async {
    await Future.wait([
      getAsync<Config>(),
      getAsync<Databases>(),
      getAsync<ScoresDatabase>(),
      getAsync<ScoreDocuments>(),
      getAsync<CollectionCovers>(),
      getAsync<PreviousVersionStore>(),
      getAsync<OwedChangesStore>(),
    ]);
    await get<TakeOverOwedChanges>()();
    await get<BringOverScoreDocuments>()();
    await Future.wait([
      getAsync<SetsDatabase>(),
      getAsync<ViewedSetsStore>(),
      getAsync<SetPosters>(),
      getAsync<ScoreSnapshots>(),
      getAsync<CollectionsDatabase>(),
      getAsync<ViewedCollectionsStore>(),
      getAsync<SyncDatesStore>(),
      getAsync<SettingsStore>(),
      getAsync<OidcUserManager>(),
      getAsync<DataOwnerStore>(),
      getAsync<ScoresApi>(),
      getAsync<SetsApi>(),
      getAsync<CollectionsApi>(),
      getAsync<SettingsNotifier>(),
      getAsync<AuthNotifier>(),
      getAsync<ScoresNotifier>(),
      getAsync<SetsNotifier>(),
      getAsync<CollectionsNotifier>(),
      getAsync<SyncEngine>(),
      getAsync<SoundsDownload>(),
    ]);
    unawaited(get<SoundsDownload>().resume());
    unawaited(Future.value(get<BringOverSession>()()));
  }
}
