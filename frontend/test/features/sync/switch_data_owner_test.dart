import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/auth/storage/data_owner_store.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/storage/viewed_collections_store.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/viewed_sets_store.dart';
import 'package:score/features/sync/behaviours/forget_favourite_scores.dart';
import 'package:score/features/sync/behaviours/forget_sets_and_collections.dart';
import 'package:score/features/sync/behaviours/switch_data_owner.dart';

import '../../test_stores.dart';

void main() {
  late Stores stores;
  late DataOwnerStore owners;
  late SwitchDataOwner switchDataOwner;
  late ViewedSetsStore viewedSets;
  late ViewedCollectionsStore viewedCollections;

  setUp(() async {
    stores = await Stores.inMemory();
    owners = DataOwnerStore(database: stores.databases.data);
    viewedSets = ViewedSetsStore(client: stores.databases.data);
    viewedCollections = ViewedCollectionsStore(client: stores.databases.data);
    switchDataOwner = SwitchDataOwner(
      owners: owners,
      forget: ForgetSetsAndCollections(
        sets: stores.sets,
        viewedSets: viewedSets,
        posters: stores.posters,
        collections: stores.collections,
        viewedCollections: viewedCollections,
        covers: stores.covers,
        syncDates: stores.syncDates,
      ),
      forgetFavouriteScores: ForgetFavouriteScores(
        scores: stores.scores,
        syncDates: stores.syncDates,
      ),
    );
    await stores.scores.put(
      Score(
        id: 'score',
        lastChangedAt: DateTime.utc(2026),
        lastViewedAt: DateTime.utc(2026),
        isFavourite: true,
      ),
    );
    await stores.syncDates.keepLastSyncedAt(SyncScores.key, DateTime.utc(2026));
    await stores.sets.put(
      ScoreSet(
        id: 'set',
        title: 'Gig',
        description: '',
        entries: const [],
        sharedWith: const [],
        isOwner: true,
        lastChangedAt: DateTime.utc(2026),
      ),
    );
    await stores.posters.write((
      setId: 'set',
      etag: '"etag"',
      setLastChangedAt: DateTime.utc(2026),
    ), Uint8List.fromList([1]));
    await stores.syncDates.keepLastSyncedAt(SyncSets.key, DateTime.utc(2026));
    await stores.covers.write(
      'book',
      CollectionCover(
        image: Uint8List.fromList(const [1, 2, 3]),
        etag: '"abc"',
        collectionLastChangedAt: DateTime.utc(2026),
      ),
    );
    await viewedSets.put(
      ViewedSet(setId: 'set', lastViewedAt: DateTime.utc(2026)),
    );
    await viewedCollections.put(
      ViewedCollection(collectionId: 'book', lastViewedAt: DateTime.utc(2026)),
    );
  });

  test('the first account to sign in keeps what is on the device', () async {
    await switchDataOwner.action('alice', null);

    expect(await owners.owner(), 'alice');
    expect(await stores.sets.getAll(), hasLength(1));
    expect(await viewedSets.getAll(), hasLength(1));
  });

  test('the same account signing in again keeps what it had', () async {
    await owners.keepOwner('alice');

    await switchDataOwner.action('alice', null);

    expect(await stores.sets.getAll(), hasLength(1));
    expect((await stores.scores.get('score'))!.isFavourite, isTrue);
    expect(
      await stores.syncDates.lastSyncedAt(SyncSets.key),
      DateTime.utc(2026),
    );
  });

  test('another account does not see what the previous one had', () async {
    await owners.keepOwner('alice');

    await switchDataOwner.action('bob', null);

    expect(await owners.owner(), 'bob');
    expect(await stores.sets.getAll(), isEmpty);
    expect(await stores.posters.kept(), isEmpty);
    expect(
      await stores.covers.collectionIds(),
      isEmpty,
      reason: 'the covers of their collections go with them',
    );
    expect(
      await viewedSets.getAll(),
      isEmpty,
      reason: 'what they opened says what they had',
    );
    expect(await viewedCollections.getAll(), isEmpty);
    final score = await stores.scores.get('score');
    expect(score, isNotNull, reason: 'the scores are for everybody');
    expect(score!.isFavourite, isFalse);
    expect(score.lastViewedAt, DateTime.utc(2026));
    expect(
      (await stores.syncDates.lastSyncedAt(SyncScores.key)).isBefore(
        DateTime.utc(2026),
      ),
      isTrue,
      reason: 'the next sync has to bring in their own favourites',
    );
    expect(
      (await stores.syncDates.lastSyncedAt(SyncSets.key)).isBefore(
        DateTime.utc(2026),
      ),
      isTrue,
    );
  });
}
