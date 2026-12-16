import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/auth/storage/data_owner_store.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sync/behaviours/forget_sets_and_collections.dart';
import 'package:score/features/sync/behaviours/switch_data_owner.dart';

import '../../test_stores.dart';

void main() {
  late Stores stores;
  late DataOwnerStore owners;
  late SwitchDataOwner switchDataOwner;

  setUp(() async {
    stores = await Stores.inMemory();
    owners = DataOwnerStore(database: stores.databases.data);
    switchDataOwner = SwitchDataOwner(
      owners: owners,
      forget: ForgetSetsAndCollections(
        sets: stores.sets,
        posters: stores.posters,
        collections: stores.collections,
        syncDates: stores.syncDates,
      ),
    );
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
  });

  test('the first account to sign in keeps what is on the device', () async {
    await switchDataOwner.action('alice', null);

    expect(await owners.owner(), 'alice');
    expect(await stores.sets.getAll(), hasLength(1));
  });

  test('the same account signing in again keeps what it had', () async {
    await owners.keepOwner('alice');

    await switchDataOwner.action('alice', null);

    expect(await stores.sets.getAll(), hasLength(1));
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
      (await stores.syncDates.lastSyncedAt(SyncSets.key)).isBefore(
        DateTime.utc(2026),
      ),
      isTrue,
    );
  });
}
