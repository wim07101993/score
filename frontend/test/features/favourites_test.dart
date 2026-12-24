import 'package:behaviour/behaviour.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/config.dart';
import 'package:score/features/collections/behaviours/save_collection_favourite.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/scores/behaviours/save_score_favourite.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/sets/behaviours/save_set_favourite.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/storage/clients.dart';

import '../test_stores.dart';

typedef _Favourite = ({
  Future<ExceptionOr<void>> Function({required bool isFavourite}) save,
  Future<bool> Function() isKept,
});

void main() {
  late Stores stores;
  late List<String> requests;
  late int status;
  late Map<String, _Favourite> favourites;

  setUp(() async {
    stores = await Stores.inMemory();
    requests = [];
    status = 204;
    final clientFactory = ApiClientFactory(
      config: ApiConfig(baseUrl: Uri.parse('http://nowhere/')),
      inner: MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        return http.Response('', status);
      }),
      authToken: () async => 'a-token',
    );
    final at = DateTime.utc(2026);
    await stores.scores.put(Score(id: 'x', lastChangedAt: at));
    await stores.sets.put(
      ScoreSet(
        id: 'x',
        title: '',
        description: '',
        entries: const [],
        sharedWith: const [],
        isOwner: false,
        lastChangedAt: at,
      ),
    );
    await stores.collections.put(
      Collection(
        id: 'x',
        title: '',
        description: '',
        entries: const [],
        sharedWith: const [],
        isOwner: false,
        canEdit: false,
        lastChangedAt: at,
      ),
    );
    favourites = {
      'scores': (
        save: ({required isFavourite}) async => await SaveScoreFavourite(
          api: ScoresApi(clientFactory: clientFactory),
          db: stores.scores,
        )(SaveScoreFavouriteParams(scoreId: 'x', isFavourite: isFavourite)),
        isKept: () async => (await stores.scores.get('x'))!.isFavourite,
      ),
      'sets': (
        save: ({required isFavourite}) async => await SaveSetFavourite(
          api: SetsApi(clientFactory: clientFactory),
          db: stores.sets,
        )(SaveSetFavouriteParams(setId: 'x', isFavourite: isFavourite)),
        isKept: () async => (await stores.sets.get('x'))!.isFavourite,
      ),
      'collections': (
        save: ({required isFavourite}) async =>
            await SaveCollectionFavourite(
              api: CollectionsApi(clientFactory: clientFactory),
              db: stores.collections,
            )(
              SaveCollectionFavouriteParams(
                collectionId: 'x',
                isFavourite: isFavourite,
              ),
            ),
        isKept: () async => (await stores.collections.get('x'))!.isFavourite,
      ),
    };
  });

  for (final path in ['scores', 'sets', 'collections']) {
    group('a favourite of the $path', () {
      test('is written to the server and kept here', () async {
        final favourite = favourites[path]!;

        expect(await favourite.save(isFavourite: true), isA<Success<void>>());
        expect(await favourite.isKept(), isTrue);

        expect(await favourite.save(isFavourite: false), isA<Success<void>>());
        expect(await favourite.isKept(), isFalse);

        expect(requests, [
          'PUT /$path/x/favourite',
          'DELETE /$path/x/favourite',
        ]);
      });

      test('the server does not take is not kept', () async {
        status = 500;
        final favourite = favourites[path]!;

        expect(await favourite.save(isFavourite: true), isA<Failed<void>>());
        expect(await favourite.isKept(), isFalse);
      });
    });
  }
}
