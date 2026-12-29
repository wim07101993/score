import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/storage/data_owner_store.dart';
import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sets/behaviours/delete_set.dart';
import 'package:score/features/sets/behaviours/delete_set_entry.dart';
import 'package:score/features/sets/behaviours/delete_set_poster.dart';
import 'package:score/features/sets/behaviours/get_score_snapshot.dart';
import 'package:score/features/sets/behaviours/get_set.dart';
import 'package:score/features/sets/behaviours/get_set_poster.dart';
import 'package:score/features/sets/behaviours/refresh_set_poster.dart';
import 'package:score/features/sets/behaviours/save_set.dart';
import 'package:score/features/sets/behaviours/save_set_entry.dart';
import 'package:score/features/sets/behaviours/save_set_entry_annotations.dart';
import 'package:score/features/sets/behaviours/save_set_entry_view.dart';
import 'package:score/features/sets/behaviours/save_set_poster.dart';
import 'package:score/features/sets/behaviours/send_unsent_annotations.dart';
import 'package:score/features/sets/behaviours/sync_score_snapshots.dart';
import 'package:score/features/sets/behaviours/sync_set_posters.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/is_syncing_sets_notifier.dart';
import 'package:score/features/sets/storage/score_snapshots.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/unsent_annotations.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/api_exception.dart';
import 'package:songbird_score/songbird_score.dart' show Fraction;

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
  final List<({String setId, String? ifNoneMatch})> posterFetches = [];
  int picturesSent = 0;
  bool postersFail = false;

  /// A change to [setId] on the server, which it says by a later moment.
  void change(String setId, ScoreSet Function(ScoreSet set) changed) {
    final set = changed(_set(setId));
    sets[setId] = set.copyWith(
      lastChangedAt: _set(setId).lastChangedAt.add(const Duration(minutes: 1)),
    );
  }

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
  Future<ScoreSet?> getSet(String setId) async {
    _failIfAsked();
    return sets[setId];
  }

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

  /// The music of the entries, by their ids.
  final Map<String, String> music = {};
  final List<String> musicFetches = [];

  @override
  Future<String?> getEntryScore(String setId, String entryId) async {
    musicFetches.add(entryId);
    if (!reachable) {
      throw ApiException(message: 'no', statusCode: null, problem: null);
    }
    return music[entryId];
  }

  final List<List<Stroke>> drawings = [];
  bool refusesDrawings = false;

  /// What happens on the server between the fetch of a set and the write.
  Future<void> Function()? whileDrawingIsSent;

  @override
  Future<List<Stroke>> putEntryAnnotations(
    String setId,
    String entryId,
    List<Stroke> strokes,
  ) async {
    _failIfAsked();
    if (refusesDrawings) {
      throw ApiException(message: 'no', statusCode: 400, problem: null);
    }
    await whileDrawingIsSent?.call();
    drawings.add(strokes);
    change(
      setId,
      (set) => set.copyWith(
        entries: [
          for (final entry in set.entries)
            if (entry.id == entryId)
              entry.copyWith(strokes: strokes)
            else
              entry,
        ],
      ),
    );
    return strokes;
  }

  @override
  Future<void> deleteSet(String setId) async {
    _failIfAsked();
    sets.remove(setId);
    deleted[setId] = DateTime.utc(2026, 11);
  }

  @override
  Future<String> putPoster(
    String setId,
    String mediaType,
    Uint8List picture,
  ) async {
    _failIfAsked();
    posters[setId] = picture;
    change(setId, (set) => set.copyWith(hasPoster: true));
    return _etagOf(picture);
  }

  @override
  Future<FetchedPoster?> getPoster(String setId, {String? ifNoneMatch}) async {
    posterFetches.add((setId: setId, ifNoneMatch: ifNoneMatch));
    if (postersFail) {
      throw ApiException(
        message: 'nothing answered',
        statusCode: null,
        problem: null,
      );
    }
    final picture = posters[setId];
    if (picture == null) return null;
    final etag = _etagOf(picture);
    if (etag == ifNoneMatch) return PosterNotModified(etag: etag);
    picturesSent++;
    return PosterPicture(etag: etag, picture: picture);
  }

  @override
  Future<void> deletePoster(String setId) async {
    _failIfAsked();
    posters.remove(setId);
    change(setId, (set) => set.copyWith(hasPoster: false));
  }
}

Stroke _stroke(int measure) => Stroke(
  partId: 'P1',
  staff: 1,
  measure: measure,
  position: Fraction.zero,
  points: const [Offset.zero, Offset(1, 1)],
);

/// The first bytes of a PNG, which is all a poster is read by on the device.
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, //
]);
final _otherPng = Uint8List.fromList([..._png, 4]);

String _etagOf(Uint8List picture) => '"${sha256.convert(picture)}"';

class _Sets({
  required final Stores store,
  required final _Api api,
}) {
  late final _fetch = FetchSet(api: api, db: store.sets);
  late final _refreshPoster = RefreshSetPoster(
    posters: store.posters,
    api: api,
  );

  late final sender = SendUnsentAnnotations(
    api: api,
    db: store.sets,
    owners: DataOwnerStore(database: store.databases.data),
    authNotifier: authNotifier,
    logger: Logger('test'),
    retryDelay: const Duration(milliseconds: 20),
  );

  late final AuthNotifier authNotifier;

  Future<void> draw({
    List<Stroke> added = const [],
    List<Stroke> erased = const [],
  }) => SaveSetEntryAnnotations(db: store.sets).action(
    UnsentAnnotations(
      setId: 'gig',
      entryId: 'opener',
      scoreId: 'misty',
      added: added,
      erased: erased,
    ),
    null,
  );

  Future<void> sync() async => await SyncSets(
    sendUnsentAnnotations: sender,
    syncScoreSnapshots: SyncScoreSnapshots(
      logger: Logger('test'),
      db: store.sets,
      snapshots: store.snapshots,
      getSnapshot: GetScoreSnapshot(
        snapshots: store.snapshots,
        documents: store.documents,
        api: api,
      ),
    ),
    logger: Logger('test'),
    authNotifier: authNotifier,
    isSyncing: IsSyncingSetsNotifier(),
    db: store.sets,
    api: api,
    syncDates: store.syncDates,
    syncPosters: SyncSetPosters(
      logger: Logger('test'),
      db: store.sets,
      posters: store.posters,
      refresh: _refreshPoster,
    ),
  ).action(null);

  Future<Uint8List?> getPoster(ScoreSet set) => GetSetPoster(
    posters: store.posters,
    refresh: _refreshPoster,
  ).action(set, null);

  Future<ScoreSet> savePoster(String setId, Uint8List picture) => SaveSetPoster(
    api: api,
    db: store.sets,
    posters: store.posters,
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
    sets = _Sets(store: store, api: api)..authNotifier = await signedIn();
    addTearDown(sets.sender.dispose);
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

  group('what is drawn on a song', () {
    setUp(() async {
      await sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday'));
      await sets.saveEntry(
        const SaveSetEntryParams(setId: 'gig', id: 'opener', scoreId: 'misty'),
      );
    });

    Future<List<Stroke>> onDevice() async =>
        (await store.sets.get('gig'))!.entries.single.strokes;
    List<Stroke> onServer() => api.sets['gig']!.entries.single.strokes;

    test('without a network is kept, and sent by a later sync', () async {
      api.writesFail = true;
      await sets.draw(added: [_stroke(1)]);
      await sets.sender.action(null);
      await sets.draw(added: [_stroke(2)]);
      expect(await onDevice(), [_stroke(1), _stroke(2)]);
      expect(api.drawings, isEmpty);

      // The app was closed in between: all that is left is what is stored.
      final later = _Sets(store: store, api: api)
        ..authNotifier = await signedIn();
      addTearDown(later.sender.dispose);
      api.writesFail = false;
      await later.sync();

      expect(onServer(), [_stroke(1), _stroke(2)]);
      expect(await onDevice(), [_stroke(1), _stroke(2)]);
      expect(await store.sets.getUnsentAnnotations(), isEmpty);
    });

    test('is sent by itself once the server can be reached', () async {
      api.writesFail = true;
      await sets.draw(added: [_stroke(1)]);
      await sets.sender.action(null);
      expect(api.drawings, isEmpty);

      api.writesFail = false;
      final waited = Stopwatch()..start();
      while ((await store.sets.getUnsentAnnotations()).isNotEmpty &&
          waited.elapsed < const Duration(seconds: 5)) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(api.drawings, [
        [_stroke(1)],
      ]);
    });

    test('stays on the device through a sync that does not know it', () async {
      await sets.draw(added: [_stroke(1)]);
      api.change('gig', (set) => set.copyWith(title: 'Saturday'));
      sets.api.refusesDrawings = true;

      await sets.sync();

      expect((await store.sets.get('gig'))!.title, 'Saturday');
      expect(await onDevice(), [_stroke(1)]);
      expect(await store.sets.getUnsentAnnotations(), hasLength(1));
    });

    test('is added to what another device drew and erased', () async {
      await sets.draw(added: [_stroke(1), _stroke(2), _stroke(3)]);
      await sets.sender.action(null);
      // Here one is erased and one drawn, and on the other device too.
      await sets.draw(added: [_stroke(4)], erased: [_stroke(1)]);
      api.change(
        'gig',
        (set) => set.copyWith(
          entries: [
            set.entries.single.copyWith(
              strokes: [
                _stroke(1),
                _stroke(3),
                _stroke(5),
              ],
            ),
          ],
        ),
      );

      await sets.sender.action(null);

      expect(onServer(), [_stroke(3), _stroke(5), _stroke(4)]);
      expect(await onDevice(), onServer());
    });

    test('while it is being sent goes after it', () async {
      await sets.draw(added: [_stroke(1)]);
      api.whileDrawingIsSent = () async {
        api.whileDrawingIsSent = null;
        await sets.draw(added: [_stroke(2)], erased: [_stroke(1)]);
      };

      await sets.sender.action(null);
      expect(onServer(), [_stroke(1)]);
      expect(await onDevice(), [_stroke(2)]);

      await sets.sender.action(null);
      expect(onServer(), [_stroke(2)]);
      expect(await store.sets.getUnsentAnnotations(), isEmpty);
    });

    test('erased and put back is on it once', () async {
      await sets.draw(added: [_stroke(1)]);
      await sets.sender.action(null);
      await sets.draw(erased: [_stroke(1)]);
      await sets.draw(added: [_stroke(1)]);

      await sets.sender.action(null);

      expect(onServer(), [_stroke(1)]);
    });

    test('is dropped once another score is played there', () async {
      await sets.draw(added: [_stroke(1)]);
      api.change(
        'gig',
        (set) => set.copyWith(
          entries: [set.entries.single.copyWith(scoreId: 'wave')],
        ),
      );

      await sets.sync();

      expect(api.drawings, isEmpty);
      expect(await onDevice(), isEmpty);
      expect(await store.sets.getUnsentAnnotations(), isEmpty);
    });

    test('that the server refuses is said, and kept', () async {
      await sets.draw(added: [_stroke(1)]);
      api.refusesDrawings = true;

      await expectLater(
        sets.sender.action(null),
        throwsA(isA<ApiException>()),
      );

      expect(await onDevice(), [_stroke(1)]);
      expect(await store.sets.getUnsentAnnotations(), hasLength(1));
    });

    test('is not sent as somebody else', () async {
      await sets.draw(added: [_stroke(1)]);
      await DataOwnerStore(
        database: store.databases.data,
      ).keepOwner('somebody else');

      await sets.sender.action(null);

      expect(api.drawings, isEmpty);
      await store.sets.clear();
      expect(await store.sets.getUnsentAnnotations(), isEmpty);
    });
  });

  group('a sync of the music', () {
    void play(Map<String, String> music) {
      api.music
        ..clear()
        ..addAll(music);
      api.sets['gig'] = ScoreSet(
        id: 'gig',
        title: 'Friday',
        description: '',
        entries: [
          for (final MapEntry(key: id, value: document) in music.entries)
            SetEntry(
              id: id,
              scoreId: 'score-$id',
              scoreDigest: ScoreSnapshots.digestOf(document),
              description: '',
              transposition: 0,
            ),
        ],
        sharedWith: const [],
        isOwner: true,
        lastChangedAt: DateTime.now().toUtc(),
      );
    }

    test('has all of it on the device, and no more than that', () async {
      play({'a': '<één/>', 'b': '<two/>', 'again': '<two/>'});
      await sets.sync();
      await sets.sync();

      expect(api.musicFetches, ['a', 'b'], reason: 'the same is fetched once');
      expect(
        await store.snapshots.read(ScoreSnapshots.digestOf('<één/>')),
        '<één/>',
      );

      play({'a': '<newer/>', 'b': '<two/>'});
      await sets.sync();

      expect(
        await store.snapshots.digests(),
        unorderedEquals([
          ScoreSnapshots.digestOf('<newer/>'),
          ScoreSnapshots.digestOf('<two/>'),
        ]),
      );
    });

    test('takes what the device has of the score itself', () async {
      play({'a': '<one/>'});
      await store.documents.write('score-a', '<one/>');

      await sets.sync();

      expect(api.musicFetches, isEmpty);
      expect(await store.snapshots.digests(), hasLength(1));
    });

    test('stops at the first one that nothing answers', () async {
      play({'a': '<one/>', 'b': '<two/>'});
      await sets.sync();
      await store.snapshots.remove(ScoreSnapshots.digestOf('<one/>'));
      await store.snapshots.remove(ScoreSnapshots.digestOf('<two/>'));
      api.musicFetches.clear();
      api.reachable = false;

      await SyncScoreSnapshots(
        logger: Logger('test'),
        db: store.sets,
        snapshots: store.snapshots,
        getSnapshot: GetScoreSnapshot(
          snapshots: store.snapshots,
          documents: store.documents,
          api: api,
        ),
      ).action(null);

      expect(api.musicFetches, ['a']);
    });
  });

  group('the poster of a set', () {
    setUp(() async {
      await sets.saveSet(const SaveSetParams(id: 'gig', title: 'Friday'));
    });

    test('is put up on the server and kept here', () async {
      final set = await sets.savePoster('gig', _png);

      expect(api.posters['gig'], _png);
      expect(set.hasPoster, isTrue);
      expect(set.lastChangedAt, api.sets['gig']!.lastChangedAt);
      expect((await store.sets.get('gig'))!.hasPoster, isTrue);
      expect(await store.posters.read('gig'), _png);
      expect(
        await store.posters.kept(),
        [
          (
            setId: 'gig',
            etag: _etagOf(_png),
            setLastChangedAt: set.lastChangedAt,
          ),
        ],
        reason:
            'the picture is kept against the set as the server changed it, so'
            ' that nothing asks after it again',
      );
    });

    test('that is no picture is turned down before it is sent', () async {
      await expectLater(
        sets.savePoster('gig', Uint8List.fromList('GIF89a'.codeUnits)),
        throwsA(isA<FormatException>()),
      );

      expect(api.posters, isEmpty);
      expect((await store.sets.get('gig'))!.hasPoster, isFalse);
    });

    test('replaced, leaves only the new picture here', () async {
      await sets.savePoster('gig', _png);
      final set = await sets.savePoster('gig', _otherPng);

      expect(await store.posters.read('gig'), _otherPng);
      expect(await store.posters.kept(), [
        (
          setId: 'gig',
          etag: _etagOf(_otherPng),
          setLastChangedAt: set.lastChangedAt,
        ),
      ]);
    });

    test('taken down, is gone from the server and from here', () async {
      await sets.savePoster('gig', _png);

      final set = await sets.deletePoster('gig');

      expect(api.posters, isEmpty);
      expect(set.hasPoster, isFalse);
      expect((await store.sets.get('gig'))!.hasPoster, isFalse);
      expect(await store.posters.kept(), isEmpty);
    });

    test('goes with the set when the set is deleted', () async {
      await sets.savePoster('gig', _png);

      await sets.deleteSet('gig');

      expect(await store.posters.kept(), isEmpty);
    });

    test('is not asked after while the set has not changed', () async {
      final set = await sets.savePoster('gig', _png);

      expect(await sets.getPoster(set), _png);
      expect(api.posterFetches, isEmpty);
    });

    test('is read from here once it is kept, network or not', () async {
      await sets.savePoster('gig', _png);
      api.change('gig', (set) => set.copyWith(title: 'Saturday'));
      api.reachable = false;

      expect(
        await sets.getPoster(api.sets['gig']!),
        _png,
        reason:
            'a poster from before the set changed is shown rather than none',
      );
      expect(api.posterFetches, isEmpty);
    });

    test('that is not kept is nothing without a network', () async {
      final set = await sets.savePoster('gig', _png);
      await store.posters.clear();
      api.reachable = false;

      expect(await sets.getPoster(set), isNull);
    });

    test(
      'replaced elsewhere, is drawn anew once the set has changed',
      () async {
        await sets.savePoster('gig', _png);
        api.posters['gig'] = _otherPng;
        api.change('gig', (set) => set);

        expect(await sets.getPoster(api.sets['gig']!), _otherPng);
        expect(api.posterFetches, [(setId: 'gig', ifNoneMatch: _etagOf(_png))]);
      },
    );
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

      expect(await store.posters.read('gig'), _png);
      expect(api.posterFetches, [(setId: 'gig', ifNoneMatch: null)]);
    });

    test('does not ask after a poster while its set has not changed', () async {
      await sets.sync();
      await sets.sync();

      expect(api.posterFetches, hasLength(1));
    });

    test('asks with its tag once the set changed, and keeps the picture it'
        ' has while that is still the poster', () async {
      await sets.sync();
      api.change('gig', (set) => set.copyWith(title: 'Saturday'));

      await sets.sync();
      await sets.sync();

      expect(api.posterFetches, [
        (setId: 'gig', ifNoneMatch: null),
        (setId: 'gig', ifNoneMatch: _etagOf(_png)),
      ]);
      expect(api.picturesSent, 1);
      expect(await store.posters.kept(), [
        (
          setId: 'gig',
          etag: _etagOf(_png),
          setLastChangedAt: api.sets['gig']!.lastChangedAt,
        ),
      ]);
    });

    test('fetches it again once it is replaced', () async {
      await sets.sync();
      await api.putPoster('gig', 'image/png', _otherPng);

      await sets.sync();

      expect(api.picturesSent, 2);
      expect(await store.posters.read('gig'), _otherPng);
      expect(
        (await store.posters.kept()).map((kept) => kept.etag),
        [_etagOf(_otherPng)],
      );
    });

    test('forgets the poster of a set that has none any more', () async {
      await sets.sync();
      await api.deletePoster('gig');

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
