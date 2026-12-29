import 'package:get_it/get_it.dart';
import 'package:score/features/observability/get_it.dart';
import 'package:score/features/scores/behaviours/delete_score.dart';
import 'package:score/features/scores/behaviours/download_engraved_score.dart';
import 'package:score/features/scores/behaviours/download_score.dart';
import 'package:score/features/scores/behaviours/get_music_xml.dart';
import 'package:score/features/scores/behaviours/get_score.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/behaviours/mark_score_viewed.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_file.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';
import 'package:score/features/scores/behaviours/save_score_favourite.dart';
import 'package:score/features/scores/behaviours/save_score_metadata.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/behaviours/upload_score.dart';
import 'package:score/features/scores/notifiers/is_syncing_scores_notifier.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/notifiers/get_it.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/databases.dart';

extension ScoresGetItExtensions on GetIt {
  void registerScores() {
    registerLazySingletonAsync<ScoresApi>(
      () async => ScoresApi(clientFactory: await getAsync<ApiClientFactory>()),
    );

    registerLazySingletonAsync(
      () async => ScoresDatabase(client: (await getAsync<Databases>()).data),
    );
    registerFactoryAsync<ScoresChanges>(
      () => getAsync<ScoresDatabase>().then((db) => db.watchAll()),
    );
    registerNotifier(
      () async => ScoresNotifier(scoreChanges: await getAsync<ScoresChanges>()),
    );

    registerFactory(() => CacheScore(monitor: get(), db: get()));
    registerFactory(() => CacheMusicXml(monitor: get(), files: get()));

    registerLazySingleton(
      () => IsSyncingScoresNotifier(),
      dispose: (notifier) => notifier.dispose(),
    );
    registerFactory(
      () => SyncScores(
        monitor: get(),
        logger: logger('Scores'),
        db: get(),
        api: get(),
        syncDates: get(),
        authNotifier: get(),
        isSyncing: get(),
        documents: get(),
      ),
    );
    registerFactory(
      () => GetScore(monitor: get(), api: get(), db: get(), cache: get()),
    );
    registerFactory(
      () => GetMusicXml(
        monitor: get(),
        logger: logger('Scores'),
        files: get(),
        db: get(),
        api: get(),
        cache: get(),
      ),
    );
    registerFactory(
      () => GetScoreWithMusicxml(
        monitor: get(),
        getScore: get(),
        getMusicxml: get(),
      ),
    );
    registerFactory(
      () => UploadScore(
        monitor: get(),
        logger: logger('Scores'),
        api: get(),
        cacheScore: get(),
        cacheMusicXml: get(),
      ),
    );
    registerFactory(
      () => SaveScoreMetadata(
        monitor: get(),
        logger: logger('Scores'),
        api: get(),
        db: get(),
        cacheMusicXml: get(),
      ),
    );
    registerFactory(
      () =>
          DeleteScore(monitor: get(), api: get(), db: get(), documents: get()),
    );
    registerFactory(
      () => MarkScoreViewed(monitor: get(), store: get(), getScore: get()),
    );
    registerFactory(
      () => SaveScoreFavourite(monitor: get(), api: get(), db: get()),
    );
    registerFactory(() => DownloadScore(monitor: get()));
    registerFactory(() => DownloadEngravedScore(monitor: get()));
    registerFactory(() => PickMusicXmlFile(monitor: get()));
    registerFactory(() => PickMusicXmlFiles(monitor: get()));
  }
}
