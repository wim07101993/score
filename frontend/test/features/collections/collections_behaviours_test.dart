import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:score/features/collections/behaviours/delete_collection.dart';
import 'package:score/features/collections/behaviours/delete_collection_cover.dart';
import 'package:score/features/collections/behaviours/delete_collection_entry.dart';
import 'package:score/features/collections/behaviours/get_collection.dart';
import 'package:score/features/collections/behaviours/get_collection_cover.dart';
import 'package:score/features/collections/behaviours/save_collection.dart';
import 'package:score/features/collections/behaviours/save_collection_cover.dart';
import 'package:score/features/collections/behaviours/save_collection_entry.dart';
import 'package:score/features/collections/behaviours/save_collection_entry_view.dart';
import 'package:score/features/collections/behaviours/sync_collection_covers.dart';
import 'package:score/features/collections/behaviours/sync_collections.dart';
import 'package:score/features/collections/models.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/notifiers/is_syncing_collections_notifier.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score_api/score_api.dart' show ProblemDetails;
import 'package:sembast/sembast.dart';

import '../../test_api.dart';
import '../../test_auth.dart';
import '../../test_stores.dart';

class _Api() extends CollectionsApi {
  this : super(clientFactory: testClientFactory());

  bool reachable = true;
  bool writesFail = false;
  Future<void> Function()? beforeEntryAnswer;
  final Map<String, Collection> collections = {};
  final Map<String, DateTime> deleted = {};
  final List<Map<String, Object?>> entryWrites = [];
  final List<Map<String, Object?>> viewWrites = [];

  Collection _collection(String collectionId) =>
      collections[collectionId] ??
      (throw StateError('no collection $collectionId on the server'));

  void _failIfAsked() {
    if (writesFail) {
      throw ApiException(
        message: 'nothing answered',
        statusCode: null,
        problem: null,
      );
    }
  }

  @override
  Future<bool> canBeReached() async => reachable;

  @override
  Future<SyncChanges<Collection>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (
    changed: collections.values.toList(growable: false),
    deleted: deleted.entries
        .map((gone) => DeletedEntity(id: gone.key, deletedAt: gone.value))
        .toList(growable: false),
  );

  @override
  Future<Collection?> getCollection(String collectionId) async =>
      collections[collectionId];

  @override
  Future<Collection> putCollection(
    String collectionId,
    Map<String, Object?> writeCollection,
  ) async {
    _failIfAsked();
    final existing = collections[collectionId];
    return collections[collectionId] = Collection(
      id: collectionId,
      title: writeCollection['title']! as String,
      description: writeCollection['description']! as String,
      entries: existing?.entries ?? const [],
      sharedWith: (writeCollection['shared_with']! as List).cast<String>(),
      isOwner: true,
      canEdit: true,
      lastChangedAt: DateTime.utc(2026, 10),
    );
  }

  @override
  Future<CollectionEntry> putEntry(
    String collectionId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    _failIfAsked();
    entryWrites.add(writeEntry);
    final collection = _collection(collectionId);
    final known = collection.entries
        .where((entry) => entry.id == entryId)
        .firstOrNull;
    final scoreId = writeEntry['score_id'] as String? ?? known?.scoreId;
    if (scoreId == null) {
      throw ApiException.fromProblemDetails(
        problem: const ProblemDetails(
          $type: 'about:blank',
          title: 'Not Found',
          status: 404,
          detail: 'no entry found',
          instance: 'urn:uuid:00000000-0000-0000-0000-000000000000',
          errorCode: ErrorCode.collectionEntryNotFound,
        ),
      );
    }
    final entry = CollectionEntry(
      id: entryId,
      scoreId: scoreId,
      title: writeEntry['title'] as String? ?? known?.title ?? '',
      description:
          writeEntry['description'] as String? ?? known?.description ?? '',
      transposition:
          writeEntry['transposition'] as int? ?? known?.transposition ?? 0,
      view: known?.view ?? const ScoreViewSettings.defaultView(),
    );
    collections[collectionId] = collection.copyWith(
      entries: [
        ...collection.entries.where((entry) => entry.id != entryId),
        entry,
      ],
    );
    await beforeEntryAnswer?.call();
    return entry;
  }

  @override
  Future<void> deleteEntry(String collectionId, String entryId) async {
    _failIfAsked();
    final collection = _collection(collectionId);
    collections[collectionId] = collection.copyWith(
      entries: collection.entries
          .where((entry) => entry.id != entryId)
          .toList(growable: false),
    );
  }

  @override
  Future<ScoreViewSettings> putEntryView(
    String collectionId,
    String entryId,
    Map<String, Object?> writeView,
  ) async {
    _failIfAsked();
    viewWrites.add(writeView);
    return ScoreViewSettings.fromJson(writeView);
  }

  @override
  Future<void> deleteCollection(String collectionId) async {
    _failIfAsked();
    collections.remove(collectionId);
    deleted[collectionId] = DateTime.utc(2026, 11);
  }

  /// The covers on the server, by collection: the image and the media type
  /// it was sent as.
  final Map<String, (Uint8List, String)> covers = {};

  /// Every time a cover was asked for, by collection, and whether it came
  /// back as unchanged rather than sent.
  final List<(String, {bool notModified})> coverRequests = [];

  DateTime _changedAt = DateTime.utc(2026, 10);

  /// Changes the collection on the server, the way writing anything about it
  /// does: later than the last time.
  void touch(String collectionId, {String? title, bool? hasCover}) {
    _changedAt = _changedAt.add(const Duration(minutes: 1));
    collections[collectionId] = _collection(collectionId).copyWith(
      title: title,
      hasCover: hasCover,
      lastChangedAt: _changedAt,
    );
  }

  static String etagOf(List<int> image) => '"${sha256.convert(image)}"';

  @override
  Future<CollectionCover?> getCover(
    Collection collection, {
    CollectionCover? kept,
  }) async {
    _failIfAsked();
    final stored = covers[collection.id];
    if (stored == null) {
      coverRequests.add((collection.id, notModified: false));
      return null;
    }
    final etag = etagOf(stored.$1);
    final notModified = kept?.etag == etag;
    coverRequests.add((collection.id, notModified: notModified));
    return notModified
        ? kept!.copyWith(collectionLastChangedAt: collection.lastChangedAt)
        : CollectionCover(
            image: stored.$1,
            etag: etag,
            collectionLastChangedAt: collection.lastChangedAt,
          );
  }

  @override
  Future<String> putCover(
    String collectionId,
    String mediaType,
    List<int> image,
  ) async {
    _failIfAsked();
    covers[collectionId] = (Uint8List.fromList(image), mediaType);
    touch(collectionId, hasCover: true);
    return etagOf(image);
  }

  @override
  Future<void> deleteCover(String collectionId) async {
    _failIfAsked();
    if (covers.remove(collectionId) != null) {
      touch(collectionId, hasCover: false);
    }
  }
}

final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, //
]);
final _jpeg = Uint8List.fromList(const [0xFF, 0xD8, 0xFF, 4, 5, 6]);

class _Collections({
  required final Stores store,
  required final _Api api,
}) {
  late final _fetch = FetchCollection(api: api, db: store.collections);

  Future<void> sync() async => await SyncCollections(
    logger: Logger('test'),
    authNotifier: await signedIn(),
    isSyncing: IsSyncingCollectionsNotifier(),
    db: store.collections,
    api: api,
    syncDates: store.syncDates,
    covers: SyncCollectionCovers(
      db: store.collections,
      covers: store.covers,
      api: api,
    ),
  ).action(null);

  Future<Collection?> getCollection(String collectionId) => GetCollection(
    db: store.collections,
    api: api,
    fetch: _fetch,
  ).action(collectionId, null);

  Future<Collection> saveCollection(SaveCollectionParams params) =>
      SaveCollection(api: api, db: store.collections).action(params, null);

  Future<Collection> saveEntry(SaveCollectionEntryParams params) =>
      SaveCollectionEntry(
        api: api,
        db: store.collections,
        fetch: _fetch,
      ).action(params, null);

  Future<Collection> deleteEntry(String collectionId, String entryId) =>
      DeleteCollectionEntry(
        api: api,
        db: store.collections,
        fetch: _fetch,
      ).action(
        DeleteCollectionEntryParams(
          collectionId: collectionId,
          entryId: entryId,
        ),
        null,
      );

  Future<Collection> saveView(SaveCollectionEntryViewParams params) =>
      SaveCollectionEntryView(
        api: api,
        db: store.collections,
        fetch: _fetch,
      ).action(params, null);

  Future<void> deleteCollection(String collectionId) => DeleteCollection(
    api: api,
    db: store.collections,
  ).action(collectionId, null);

  Future<Collection> saveCover(String collectionId, Uint8List image) =>
      SaveCollectionCover(
        api: api,
        db: store.collections,
        covers: store.covers,
      ).action(
        SaveCollectionCoverParams(collectionId: collectionId, image: image),
        null,
      );

  Future<Collection> deleteCover(String collectionId) => DeleteCollectionCover(
    api: api,
    db: store.collections,
    covers: store.covers,
    fetch: _fetch,
  ).action(collectionId, null);

  Future<Uint8List?> getCover(Collection collection) => GetCollectionCover(
    covers: store.covers,
    api: api,
  ).action(collection, null);
}

/// Lists only what changed since it was asked, as the server does.
class _ApiThatListsChanges() extends _Api {
  @override
  Future<SyncChanges<Collection>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (
    changed: collections.values
        .where((collection) => !collection.lastChangedAt.isBefore(since))
        .toList(growable: false),
    deleted: const <DeletedEntity>[],
  );
}

void main() {
  late Stores store;
  late _Api api;
  late _Collections collections;

  setUp(() async {
    store = await Stores.inMemory();
    api = _Api();
    collections = _Collections(store: store, api: api);
  });

  group('a version that does not know the entries have titles', () {
    Collection book(String id, int day, {String title = ''}) => Collection(
      id: id,
      title: id,
      description: '',
      entries: [CollectionEntry(id: 'e-$id', scoreId: 's-$id', title: title)],
      sharedWith: const [],
      isOwner: true,
      canEdit: true,
      lastChangedAt: DateTime.utc(2026, 12, day),
    );

    Future<void> storeWithoutTitle(Collection collection) => store
        .collections
        .store
        .record(collection.id)
        .put(store.databases.data, {
          ...collection.toJson(),
          'entries': [
            for (final entry in collection.entries)
              {...entry.toJson()}..remove('title'),
          ],
        });

    late _ApiThatListsChanges api;

    setUp(() {
      api = _ApiThatListsChanges()
        ..collections['old'] = book('old', 20, title: 'Les feuilles mortes')
        ..collections['new'] = book('new', 22, title: 'La mer');
      collections = _Collections(store: store, api: api);
    });

    Future<String?> storedTitle() async =>
        (await store.collections.get('old'))?.entries.single.title;

    test('left out titles that are fetched after the update', () async {
      await storeWithoutTitle(book('old', 20));
      await storeWithoutTitle(book('new', 22));
      await store.syncDates.keepLastSyncedAt(
        'collections',
        DateTime.utc(2026, 12, 22),
      );

      await collections.sync();

      expect(await storedTitle(), 'Les feuilles mortes');
    });

    test('leaves them out again from another tab', () async {
      await collections.sync();
      await storeWithoutTitle(book('old', 20));

      await collections.sync();

      expect(await storedTitle(), 'Les feuilles mortes');
    });

    test('forgets the collections from another tab', () async {
      await collections.sync();
      await store.syncDates.removeWithIds(['collections']);
      await store.collections.clear();

      await collections.sync();

      expect(await storedTitle(), 'Les feuilles mortes');
    });

    test('is no reason to fetch everything once they are stored', () async {
      await collections.sync();
      await store.collections.remove('old');

      await collections.sync();

      expect(await storedTitle(), isNull);
    });
  });

  group('saving a collection', () {
    test('writes it to the server and keeps the answer', () async {
      await collections.saveCollection(
        const SaveCollectionParams(id: 'book', title: 'The Real Book'),
      );

      expect(api.collections['book']!.title, 'The Real Book');
      expect((await store.collections.get('book'))!.title, 'The Real Book');
    });

    test('keeps nothing when the server does not take it', () async {
      api.writesFail = true;

      await expectLater(
        collections.saveCollection(
          const SaveCollectionParams(id: 'book', title: 'The Real Book'),
        ),
        throwsA(isA<ApiException>()),
      );
      expect(await store.collections.get('book'), isNull);
    });
  });

  group('a piece of a collection', () {
    setUp(() async {
      await collections.saveCollection(
        const SaveCollectionParams(id: 'book', title: 'The Real Book'),
      );
    });

    test('is sent whole when it is new, as older servers want it', () async {
      await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          scoreId: 'score-1',
        ),
      );

      expect(api.entryWrites.single, {
        'score_id': 'score-1',
        'description': '',
        'transposition': 0,
      });
    });

    test('is not brought back by an answer that comes late', () async {
      await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          scoreId: 'score-1',
        ),
      );
      api.beforeEntryAnswer = () => store.collections.updateExisting(
        'book',
        (book) => book.copyWith(entries: const []),
      );

      await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          title: 'La mer',
        ),
      );

      expect((await store.collections.get('book'))!.entries, isEmpty);
    });

    test('is written to the server and read back', () async {
      final collection = await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          scoreId: 'score-1',
          transposition: -2,
        ),
      );

      expect(collection.entries.single.scoreId, 'score-1');
      expect(api.entryWrites.single, {
        'score_id': 'score-1',
        'transposition': -2,
      });
      expect(
        (await store.collections.get('book'))!.entries.single.id,
        'e1',
      );
    });

    test('is called what is written, and else what the server says', () async {
      await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          scoreId: 'score-1',
          title: ' Les feuilles mortes ',
        ),
      );
      expect(api.entryWrites.last['title'], 'Les feuilles mortes');

      var collection = await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          transposition: 2,
        ),
      );
      expect(api.entryWrites.last, isNot(contains('title')));
      expect(collection.entries.single.title, 'Les feuilles mortes');

      collection = await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          title: '',
        ),
      );
      expect(api.entryWrites.last['title'], '');
      expect(collection.entries.single.title, '');
    });

    test('keeps what somebody else changed about it in the meantime', () async {
      await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          scoreId: 'score-1',
        ),
      );
      api.collections['book'] = api.collections['book']!.copyWith(
        entries: const [
          CollectionEntry(
            id: 'e1',
            scoreId: 'score-1',
            description: 'page 14',
            transposition: -2,
          ),
        ],
      );

      final collection = await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          title: 'Les feuilles mortes',
        ),
      );

      expect(api.entryWrites.last, {'title': 'Les feuilles mortes'});
      expect(collection.entries.single.description, 'page 14');
      expect(collection.entries.single.transposition, -2);
    });

    test('is not put back in once somebody else took it out', () async {
      await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          scoreId: 'score-1',
        ),
      );
      api.collections['book'] = api.collections['book']!.copyWith(
        entries: const [],
      );

      await expectLater(
        collections.saveEntry(
          const SaveCollectionEntryParams(
            collectionId: 'book',
            id: 'e1',
            title: 'Les feuilles mortes',
          ),
        ),
        throwsA(isA<ApiException>()),
      );

      expect(api.collections['book']!.entries, isEmpty);
      expect((await store.collections.get('book'))!.entries, isEmpty);
    });

    test('is not put in twice', () async {
      await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          scoreId: 'score-1',
        ),
      );

      await expectLater(
        collections.saveEntry(
          const SaveCollectionEntryParams(
            collectionId: 'book',
            scoreId: 'score-1',
          ),
        ),
        throwsA(
          isA<ScoreAlreadyInCollectionException>().having(
            (error) => error.entryId,
            'entryId',
            'e1',
          ),
        ),
      );
      expect(api.entryWrites, hasLength(1));
    });

    test('without a score is refused', () async {
      await expectLater(
        collections.saveEntry(
          const SaveCollectionEntryParams(
            collectionId: 'book',
            description: 'page 12',
          ),
        ),
        throwsA(isA<PieceWithoutAScoreException>()),
      );
      expect(api.entryWrites, isEmpty);
    });

    test('is taken out on the server and here', () async {
      await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          scoreId: 'score-1',
        ),
      );

      final collection = await collections.deleteEntry('book', 'e1');

      expect(collection.entries, isEmpty);
      expect((await store.collections.get('book'))!.entries, isEmpty);
    });

    test('is read the way this player says', () async {
      await collections.saveEntry(
        const SaveCollectionEntryParams(
          collectionId: 'book',
          id: 'e1',
          scoreId: 'score-1',
        ),
      );

      final collection = await collections.saveView(
        const SaveCollectionEntryViewParams(
          collectionId: 'book',
          entryId: 'e1',
          zoom: 1.5,
        ),
      );

      expect(api.viewWrites.single, {
        'transposition': 0,
        'hidden_parts': <String>[],
        'zoom': 1.5,
      });
      expect(collection.entries.single.view.zoom, 1.5);
      expect(
        (await store.collections.get('book'))!.entries.single.view.zoom,
        1.5,
      );
    });
  });

  group('deleting a collection', () {
    test('takes it off the server and off this device', () async {
      await collections.saveCollection(
        const SaveCollectionParams(id: 'book', title: 'The Real Book'),
      );

      await collections.deleteCollection('book');

      expect(api.collections, isEmpty);
      expect(await store.collections.get('book'), isNull);
    });
  });

  group('getting a collection', () {
    test('asks the server for one this device does not have', () async {
      await collections.saveCollection(
        const SaveCollectionParams(id: 'book', title: 'The Real Book'),
      );
      await store.collections.remove('book');

      final collection = await collections.getCollection('book');

      expect(collection?.title, 'The Real Book');
      expect(await store.collections.get('book'), isNotNull);
    });

    test('is nothing when the server cannot be reached', () async {
      api.reachable = false;

      expect(await collections.getCollection('book'), isNull);
    });
  });

  group('a sync', () {
    test('keeps what changed on the server', () async {
      api.collections['book'] = Collection(
        id: 'book',
        title: 'The Real Book',
        description: '',
        entries: const [],
        sharedWith: const [],
        isOwner: false,
        canEdit: false,
        lastChangedAt: DateTime.utc(2026, 9),
      );

      await collections.sync();

      expect((await store.collections.get('book'))!.isOwner, isFalse);
      expect(
        await store.syncDates.lastSyncedAt(SyncCollections.key),
        DateTime.utc(2026, 9),
      );
    });

    test('forgets what was deleted on the server', () async {
      await collections.saveCollection(
        const SaveCollectionParams(id: 'book', title: 'The Real Book'),
      );
      api.collections.remove('book');
      api.deleted['book'] = DateTime.utc(2026, 11);

      await collections.sync();

      expect(await store.collections.get('book'), isNull);
      expect(
        await store.syncDates.lastSyncedAt(SyncCollections.key),
        DateTime.utc(2026, 11),
      );
    });
  });

  group('the cover of a collection', () {
    setUp(() async {
      await collections.saveCollection(
        const SaveCollectionParams(id: 'book', title: 'The Real Book'),
      );
    });

    Future<Collection> stored() async => (await store.collections.get('book'))!;

    test('is kept here with its tag once the server has it', () async {
      final collection = await collections.saveCover('book', _png);

      expect(collection.hasCover, isTrue);
      expect((await stored()).hasCover, isTrue);
      final kept = (await store.covers.read('book'))!;
      expect(kept.image, _png);
      expect(kept.etag, _Api.etagOf(_png));
      expect(await collections.getCover(collection), _png);
      expect(
        api.coverRequests,
        isEmpty,
        reason: 'the device that uploaded a cover has no reason to fetch it',
      );
    });

    test('that is replaced is shown and kept as the one for the collection '
        'as the server now has it', () async {
      final first = await collections.saveCover('book', _png);

      final replaced = await collections.saveCover('book', _jpeg);

      expect(
        replaced.lastChangedAt.isAfter(first.lastChangedAt),
        isTrue,
        reason: 'what shows the cover redraws when the collection changes',
      );
      expect((await stored()).lastChangedAt, replaced.lastChangedAt);
      expect(
        (await store.covers.read('book'))!.collectionLastChangedAt,
        replaced.lastChangedAt,
      );
      expect(await collections.getCover(replaced), _jpeg);

      await collections.sync();
      expect(
        api.coverRequests,
        isEmpty,
        reason:
            'the device that replaced a cover has no reason to ask about it',
      );
    });

    test('is sent as the kind of image it is', () async {
      await collections.saveCover('book', _jpeg);

      expect(api.covers['book']!.$2, CollectionCover.jpeg);
    });

    test('that is not an image is refused before it is sent', () async {
      await expectLater(
        collections.saveCover('book', Uint8List.fromList('GIF89a'.codeUnits)),
        throwsA(isA<CoverIsNotAnImageException>()),
      );
      expect(api.covers, isEmpty);
    });

    test('that is too large is refused before it is sent', () async {
      final tooLarge = Uint8List(CollectionCover.maxBytes + 1)
        ..setAll(0, _jpeg);

      await expectLater(
        collections.saveCover('book', tooLarge),
        throwsA(isA<CoverIsTooLargeException>()),
      );
      expect(api.covers, isEmpty);
    });

    test('is taken off on the server and here', () async {
      await collections.saveCover('book', _png);

      final collection = await collections.deleteCover('book');

      expect(collection.hasCover, isFalse);
      expect((await stored()).hasCover, isFalse);
      expect(await store.covers.read('book'), isNull);
      expect(await collections.getCover(collection), isNull);
    });

    test('is fetched by a sync, and not asked about again while the '
        'collection has not changed', () async {
      await api.putCover('book', CollectionCover.png, _png);

      await collections.sync();
      await collections.sync();

      expect(api.coverRequests, [('book', notModified: false)]);
      expect((await store.covers.read('book'))!.image, _png);
    });

    test('is asked about, not fetched, when the collection changed but the '
        'cover did not', () async {
      await api.putCover('book', CollectionCover.png, _png);
      await collections.sync();

      api.touch('book', title: 'The Real Book, vol. 1');
      await collections.sync();
      await collections.sync();

      expect(api.coverRequests, [
        ('book', notModified: false),
        ('book', notModified: true),
      ]);
      expect((await store.covers.read('book'))!.image, _png);
    });

    test('that was replaced is fetched again by a sync', () async {
      await collections.saveCover('book', _png);
      await api.putCover('book', CollectionCover.jpeg, _jpeg);

      await collections.sync();

      expect(api.coverRequests, [('book', notModified: false)]);
      expect((await store.covers.read('book'))!.image, _jpeg);
    });

    test('that was taken off elsewhere is let go of by a sync', () async {
      await collections.saveCover('book', _png);
      await api.deleteCover('book');

      await collections.sync();

      expect(await store.covers.collectionIds(), isEmpty);
      expect(api.coverRequests, isEmpty);
    });

    test('of a collection that is gone is let go of by a sync', () async {
      await collections.saveCover('book', _png);
      api.collections.remove('book');
      api.deleted['book'] = DateTime.utc(2026, 12);

      await collections.sync();

      expect(await store.covers.collectionIds(), isEmpty);
    });

    test('is read from here while the collection has not changed', () async {
      final collection = await collections.saveCover('book', _png);
      api.reachable = false;

      expect(await collections.getCover(collection), _png);
    });

    test('is asked about when the collection changed since it was kept, and '
        'shown as it is when nobody can be asked', () async {
      await collections.saveCover('book', _png);
      await api.putCover('book', CollectionCover.jpeg, _jpeg);
      final changed = api.collections['book']!;

      api.reachable = false;
      expect(await collections.getCover(changed), _png);

      api.reachable = true;
      expect(await collections.getCover(changed), _jpeg);
      expect((await store.covers.read('book'))!.image, _jpeg);
    });

    test(
      'that is not here is nothing when the server cannot be reached',
      () async {
        await api.putCover('book', CollectionCover.png, _png);
        api.reachable = false;

        expect(await collections.getCover(api.collections['book']!), isNull);
      },
    );
  });
}
