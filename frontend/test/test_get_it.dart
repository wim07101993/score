import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:oidc/oidc.dart';
import 'package:score/config.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/sets/storage/score_snapshots.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/get_it.dart';
import 'package:score/storage/databases.dart';

import 'test_oidc.dart';

extension TestGetItExtensions on GetIt {
  Future<void> registerForTesting({
    Map<String, Object?>? user,
    Map<String, Object?>? userInfo,
  }) async {
    pushNewScope();
    registerLazySingletonAsync<Config>(
      () async => Config(
        oidc: OidcConfig.fromJson({
          'discoveryEndpoint':
              'https://auth.invalid/.well-known/openid-configuration',
          'healthzEndpoint': 'https://auth.invalid/healthz',
          'rolesKey': 'roles',
          'client': {
            'clientId': 'test',
            'redirectUri': 'http://localhost:3000/redirect.html',
          },
        }),
        api: ApiConfig(baseUrl: Uri.parse('https://api.invalid/')),
      ),
    );
    registerLazySingletonAsync(() => Databases.inMemory());
    registerLazySingletonAsync<ScoreDocuments>(
      () async => InMemoryScoreDocuments(),
    );
    registerLazySingletonAsync<CollectionCovers>(
      () async => InMemoryCollectionCovers(),
    );
    registerLazySingletonAsync<KeptSounds>(() async => InMemoryKeptSounds());
    registerLazySingleton(() => http.Client());
    registerFeatures();
    unregister<SetPosters>();
    registerLazySingletonAsync<SetPosters>(() async => InMemorySetPosters());
    unregister<ScoreSnapshots>();
    registerLazySingletonAsync(
      () async => ScoreSnapshots(documents: InMemoryScoreDocuments()),
    );
    unregister<OidcUserManager>();
    registerLazySingletonAsync<OidcUserManager>(
      () async => TestOidcUserManager(
        user: user == null
            ? null
            : await testOidcUser(claims: user, userInfo: userInfo),
      ),
    );

    await resolveDependencies();
  }
}
