import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sets/behaviours/delete_set.dart';
import 'package:score/features/sets/behaviours/delete_set_entry.dart';
import 'package:score/features/sets/behaviours/delete_set_poster.dart';
import 'package:score/features/sets/behaviours/get_set.dart';
import 'package:score/features/sets/behaviours/get_set_poster.dart';
import 'package:score/features/sets/behaviours/save_set.dart';
import 'package:score/features/sets/behaviours/save_set_entry.dart';
import 'package:score/features/sets/behaviours/save_set_entry_view.dart';
import 'package:score/features/sets/behaviours/save_set_poster.dart';
import 'package:score/features/sets/behaviours/sync_set_posters.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/is_syncing_sets_notifier.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/api_exception.dart';

import '../../test_api.dart';
import '../../test_auth.dart';
import '../../test_stores.dart';

class _Api() extends SetsApi {
  this : super(clientFactory: testClientFactory());

  bool reachable = true;
  bool writesFail = false;
  final Map<String, ScoreSet> sets = {};
  final Map<String, DateTime> deleted = {};
  final List<Map<String, Object?>> entryWrites = [];
  final List<Map<String, Object?>> viewWrites = [];
  final List<DateTime> since = [];
  final Map<String, Uint8List> posters = {};
  final List<String> posterFetches = [];
  bool postersFail = false;

  ScoreSet _set(String setId) =>
      sets[setId] ?? (throw StateError('no set $setId on the server'));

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
  Future<SyncChanges<ScoreSet>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async {
    this.since.add(since);
    return (
      changed: sets.values.toList(growable: false),
      deleted: deleted.entries
          .map((gone) => DeletedEntity(id: gone.key, deletedAt: gone.value))
          .toList(growable: false),
    );
  }

  @override
  Future<ScoreSet?> getSet(String setId) async => sets[setId];

  @override
  Future<ScoreSet> putSet(String setId, Map<String, Object?> writeSet) async {
    _failIfAsked();
    final existing = sets[setId];
    return sets[setId] = ScoreSet(
      id: setId,
      title: writeSet['title']! as String,
      description: writeSet['description']! as String,
      entries: existing?.entries ?? const [],
      sharedWith: (writeSet['shared_with']! as List).cast<String>(),
      isOwner: true,
      lastChangedAt: DateTime.utc(2026, 10),
    );
  }

  @override
  Future<({SetEntry entry, int? position})> putEntry(
    String setId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    _failIfAsked();
    entryWrites.add(writeEntry);
    final set = _set(setId);
    final known = set.entries.where((entry) => entry.id == entryId).firstOrNull;
    final entry = SetEntry(
      id: entryId,
      scoreId: writeEntry['score_id'] as String?,
      description: writeEntry['description']! as String,
      transposition: writeEntry['transposition']! as int,
      view: known?.view ?? const ScoreViewSettings.defaultView(),
    );
    final others = set.entries.where((entry) => entry.id != entryId).toList();
    final position = (writeEntry['position']! as int).clamp(0, others.length);
    sets[setId] = set.copyWith(
      entries: [
        ...others.sublist(0, position),
        entry,
        ...others.sublist(position),
      ],
    );
    return (entry: entry, position: position);
  }

  @override
  Future<void> deleteEntry(String setId, String entryId) async {
    _failIfAsked();
    final set = _set(setId);
    sets[setId] = set.copyWith(
      entries: set.entries
          .where((entry) => entry.id != entryId)
          .toList(growable: false),
    );
  }

  @override
  Future<ScoreViewSettings> putEntryView(
    String setId,
    String entryId,
    Map<String, Object?> writeView,
  ) async {
    _failIfAsked();
    viewWrites.add(writeView);
    return ScoreViewSettings.fromJson(writeView);
  }

  @override
  Future<void> deleteSet(String setId) async {
    _failIfAsked();
    sets.remove(setId);
    deleted[setId] = DateTime.utc(2026, 11);
  }

  @override
  Future<SetPoster> putPoster(
    String setId,
    String mediaType,
    Uint8List picture,
  ) async {
    _failIfAsked();
    posters[setId] = picture;
    final poster = SetPoster(
      mediaType: mediaType,
      width: 2,
      height: 3,
      digest: sha256.convert(picture).toString(),
    );
    sets[setId] = _set(setId).withPoster(poster);
    return poster;
  }

  @override
  Future<Uint8List?> getPoster(String setId) async {
    posterFetches.add(setId);
    if (postersFail) {
      throw ApiException(
        message: 'nothing answered',
        statusCode: null,
        problem: null,
      );
    }
    return posters[setId];
  }

  @override
  Future<void> deletePoster(String setId) async {
    _failIfAsked();
    posters.remove(setId);
    sets[setId] = _set(setId).withPoster(null);
  }
}

/// The first bytes of a PNG, which is all a poster is read by on the device.
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, //
]);
final _otherPng = Uint8List.fromList([..._png, 4]);

String _digestOf(Uint8List picture) => sha256.convert(picture).toString();

class _Sets({
  required final Stores store,
  required final _Api api,
}) {
  late final _fetch = FetchSet(api: api, db: store.sets);
  late final _getPoster = GetSetPoster(posters: store.posters, api: api);

  Future<void> sync() async => await SyncSets(
    logger: Logger('test'),
    authNotifier: await signedIn(),
    isSyncing: IsSyncingSetsNotifier(),
    db: store.sets,
    api: api,
    syncDates: store.syncDates,
    syncPosters: SyncSetPosters(
      logger: Logger('test'),
      db: store.sets,
      posters: store.posters,
      getPoster: _getPoster,
    ),
  ).action(null);

  Future<Uint8List?> getPoster(ScoreSet set) => _getPoster.action(set, null);

  Future<ScoreSet> savePoster(String setId, Uint8List picture) => SaveSetPoster(
    api: api,
    db: store.sets,
    posters: store.posters,
    fetch: _fetch,
  ).action(SaveSetPosterParams(setId: setId, picture: picture), null);

  Future<ScoreSet> deletePoster(String setId) => DeleteSetPoster(
    api: api,
    db: store.sets,
    posters: store.posters,
    fetch: _fetch,
  ).action(setId, null);

  Future<ScoreSet?> getSet(String setId) =>
      GetSet(db: store.sets, api: api, fetch: _fetch).action(setId, null);

  Future<ScoreSet> saveSet(SaveSetParams params) =>
      SaveSet(api: api, db: store.sets).action(params, null);

  Future<ScoreSet> saveEntry(SaveSetEntryParams params) => SaveSetEntry(
    api: api,
    db: store.sets,
    fetch: _fetch,
  ).action(params, null);

  Future<ScoreSet> deleteEntry(String setId, String entryId) => DeleteSetEntry(
    api: api,
    db: store.sets,
    fetch: _fetch,
  ).action(DeleteSetEntryParams(setId: setId, entryId: entryId), null);

  Future<ScoreSet> saveView(SaveSetEntryViewParams params) => SaveSetEntryView(
    api: api,
    db: store.sets,
    fetch: _fetch,
  ).action(params, null);

  Future<void> deleteSet(String setId) =>
      DeleteSet(api: api, db: store.sets, posters: store.posters).action(
        setId,
        null,
      );
}

void main() {
  late Stores store;
  late _Api api;
  late _Sets sets;

  setUp(() async {
    store = await Stores.inMemory();
    api = _Api();
    sets = _Sets(store: store, api: api);
  });

  group('saving a set', () {
    test('writes it to the server and keeps the answer', () async {
      final saved = await sets.saveSet(
        const SaveSetParams(
          id: 'gig',
          title: 'Friday',
          sharedWith: [' Bas@Example.com', 'bas@example.com'],
        ),
      );

      expect(api.sets['gig']!.title, 'Friday');
      expect(saved.sharedWith, ['bas@example.com']);
      expect((await store.sets.get('gig'))!.title, 'Friday');
    });

    test('keeps nothing when the server does not take it', () async {
      api.writesFail = true;

      await expectLater(
        sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday')),
        throwsA(isA<ApiException>()),
      );
      expect(await store.sets.get('gig'), isNull);
    });
  });

  group('a song of a set', () {
    setUp(() async {
      await sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday'));
    });

    test('goes on the end when no place is said', () async {
      await sets.saveEntry(
        const SaveSetEntryParams(setId: 'gig', id: 'a', scoreId: 'score-a'),
      );
      final set = await sets.saveEntry(
        const SaveSetEntryParams(setId: 'gig', id: 'b', scoreId: 'score-b'),
      );

      expect(set.entries.map((entry) => entry.id), ['a', 'b']);
      expect(api.entryWrites.last['position'], 1);
      expect(
        (await store.sets.get('gig'))!.entries.map((entry) => entry.id),
        ['a', 'b'],
      );
    });

    test('stays where it is when only its note changes', () async {
      for (final id in ['a', 'b', 'c']) {
        await sets.saveEntry(
          SaveSetEntryParams(setId: 'gig', id: id, scoreId: 'score-$id'),
        );
      }

      final set = await sets.saveEntry(
        const SaveSetEntryParams(setId: 'gig', id: 'a', description: 'slow'),
      );

      expect(set.entries.map((entry) => entry.id), ['a', 'b', 'c']);
      expect(api.entryWrites.last, {
        'score_id': 'score-a',
        'description': 'slow',
        'transposition': 0,
        'position': 0,
      });
    });

    test('moves to the place it is written at', () async {
      for (final id in ['a', 'b', 'c']) {
        await sets.saveEntry(
          SaveSetEntryParams(setId: 'gig', id: id, scoreId: 'score-$id'),
        );
      }

      final set = await sets.saveEntry(
        const SaveSetEntryParams(setId: 'gig', id: 'c', position: 0),
      );

      expect(set.entries.map((entry) => entry.id), ['c', 'a', 'b']);
    });

    test('that was deleted meanwhile is not written back', () async {
      await sets.saveEntry(
        const SaveSetEntryParams(setId: 'gig', id: 'a', scoreId: 'score-a'),
      );
      await sets.deleteEntry('gig', 'a');
      api.entryWrites.clear();

      final set = await sets.saveEntry(
        const SaveSetEntryParams(setId: 'gig', id: 'a', description: 'late'),
      );

      expect(api.entryWrites, isEmpty);
      expect(set.entries, isEmpty);
    });

    test('is taken out on the server and here', () async {
      await sets.saveEntry(
        const SaveSetEntryParams(setId: 'gig', id: 'a', scoreId: 'score-a'),
      );

      final set = await sets.deleteEntry('gig', 'a');

      expect(set.entries, isEmpty);
      expect((await store.sets.get('gig'))!.entries, isEmpty);
    });
  });

  group('how a song is read', () {
    setUp(() async {
      await sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday'));
      await sets.saveEntry(
        const SaveSetEntryParams(setId: 'gig', id: 'a', scoreId: 'score-a'),
      );
      await sets.saveView(
        const SaveSetEntryViewParams(
          setId: 'gig',
          entryId: 'a',
          hiddenParts: ['P2'],
          zoom: 2,
        ),
      );
    });

    test('is written whole, with what is not said kept as it is', () async {
      final set = await sets.saveView(
        const SaveSetEntryViewParams(
          setId: 'gig',
          entryId: 'a',
          transposition: 3,
        ),
      );

      expect(api.viewWrites.last, {
        'transposition': 3,
        'hidden_parts': ['P2'],
        'zoom': 2.0,
      });
      expect(set.entries.single.view.transposition, 3);
      expect(set.entries.single.view.hiddenParts, ['P2']);
      expect(
        (await store.sets.get('gig'))!.entries.single.view.transposition,
        3,
      );
    });
  });

  group('deleting a set', () {
    test('takes it off the server and off this device', () async {
      await sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday'));

      await sets.deleteSet('gig');

      expect(api.sets, isEmpty);
      expect(await store.sets.get('gig'), isNull);
    });
  });

  group('getting a set', () {
    test('asks the server for one this device does not have', () async {
      await sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday'));
      await store.sets.remove('gig');

      final set = await sets.getSet('gig');

      expect(set?.title, 'Friday');
      expect(await store.sets.get('gig'), isNotNull);
    });

    test('is nothing when the server cannot be reached', () async {
      api.reachable = false;

      expect(await sets.getSet('gig'), isNull);
    });
  });

  group('a sync', () {
    test('keeps what changed on the server', () async {
      api.sets['gig'] = ScoreSet(
        id: 'gig',
        title: 'Friday',
        description: '',
        entries: const [],
        sharedWith: const [],
        isOwner: false,
        lastChangedAt: DateTime.utc(2026, 9),
      );

      await sets.sync();

      expect((await store.sets.get('gig'))!.isOwner, isFalse);
      expect(
        await store.syncDates.lastSyncedAt(SyncSets.key),
        DateTime.utc(2026, 9),
      );
    });

    test('forgets what was deleted on the server', () async {
      await sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday'));
      api.sets.remove('gig');
      api.deleted['gig'] = DateTime.utc(2026, 11);

      await sets.sync();

      expect(await store.sets.get('gig'), isNull);
      expect(
        await store.syncDates.lastSyncedAt(SyncSets.key),
        DateTime.utc(2026, 11),
      );
    });
  });

  group('the poster of a set', () {
    setUp(() async {
      await sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday'));
    });

    test('is put up on the server and kept here', () async {
      final set = await sets.savePoster('gig', _png);

      expect(api.posters['gig'], _png);
      expect(set.poster?.mediaType, 'image/png');
      expect(set.poster?.digest, _digestOf(_png));
      expect((await store.sets.get('gig'))!.poster?.digest, _digestOf(_png));
      expect(await store.posters.read('gig', _digestOf(_png)), _png);
    });

    test('that is no picture is turned down before it is sent', () async {
      await expectLater(
        sets.savePoster('gig', Uint8List.fromList('GIF89a'.codeUnits)),
        throwsA(isA<FormatException>()),
      );

      expect(api.posters, isEmpty);
      expect((await store.sets.get('gig'))!.poster, isNull);
    });

    test('replaced, leaves only the new picture here', () async {
      await sets.savePoster('gig', _png);
      await sets.savePoster('gig', _otherPng);

      expect(await store.posters.kept(), [
        (setId: 'gig', digest: _digestOf(_otherPng)),
      ]);
    });

    test('taken down, is gone from the server and from here', () async {
      await sets.savePoster('gig', _png);

      final set = await sets.deletePoster('gig');

      expect(api.posters, isEmpty);
      expect(set.poster, isNull);
      expect((await store.sets.get('gig'))!.poster, isNull);
      expect(await store.posters.kept(), isEmpty);
    });

    test('goes with the set when the set is deleted', () async {
      await sets.savePoster('gig', _png);

      await sets.deleteSet('gig');

      expect(await store.posters.kept(), isEmpty);
    });

    test('is read from here once it is kept, network or not', () async {
      final set = await sets.savePoster('gig', _png);
      api.reachable = false;

      expect(await sets.getPoster(set), _png);
      expect(api.posterFetches, isEmpty);
    });

    test('that is not kept is nothing without a network', () async {
      final set = await sets.savePoster('gig', _png);
      await store.posters.clear();
      api.reachable = false;

      expect(await sets.getPoster(set), isNull);
    });
  });

  group('a sync of the posters', () {
    setUp(() async {
      await sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday'));
      await sets.savePoster('gig', _png);
      await store.posters.clear();
      await store.sets.remove('gig');
    });

    test('fetches a poster this device does not have', () async {
      await sets.sync();

      expect(await store.posters.read('gig', _digestOf(_png)), _png);
      expect(api.posterFetches, ['gig']);
    });

    test('does not fetch a poster this device already has', () async {
      await sets.sync();
      await sets.sync();

      expect(api.posterFetches, ['gig']);
    });

    test('fetches it again once it is replaced', () async {
      await sets.sync();
      api.posters['gig'] = _otherPng;
      api.sets['gig'] = api.sets['gig']!.withPoster(
        SetPoster(
          mediaType: 'image/png',
          width: 2,
          height: 3,
          digest: _digestOf(_otherPng),
        ),
      );

      await sets.sync();

      expect(api.posterFetches, ['gig', 'gig']);
      expect(await store.posters.kept(), [
        (setId: 'gig', digest: _digestOf(_otherPng)),
      ]);
    });

    test('forgets the poster of a set that has none any more', () async {
      await sets.sync();
      api.sets['gig'] = api.sets['gig']!.withPoster(null);

      await sets.sync();

      expect(await store.posters.kept(), isEmpty);
    });

    test('forgets the poster of a set that was deleted', () async {
      await sets.sync();
      api.sets.remove('gig');
      api.deleted['gig'] = DateTime.utc(2026, 11);

      await sets.sync();

      expect(await store.posters.kept(), isEmpty);
    });

    test('that cannot fetch a poster still keeps the sets', () async {
      api.postersFail = true;

      await sets.sync();

      expect(await store.sets.get('gig'), isNotNull);
      expect(await store.posters.kept(), isEmpty);
    });
  });
}
