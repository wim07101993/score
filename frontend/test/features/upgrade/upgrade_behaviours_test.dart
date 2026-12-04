import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/upgrade/behaviours/send_owed_changes.dart';
import 'package:score/features/upgrade/behaviours/take_over_owed_changes.dart';
import 'package:score/features/upgrade/storage/owed_changes_store.dart';
import 'package:score/features/upgrade/storage/previous_version_store.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/databases.dart';

import '../../test_api.dart';

class _SetsApi() extends SetsApi {
  this : super(clientFactory: testClientFactory());

  bool reachable = true;
  int? failWith;
  final List<String> calls = [];
  final List<Map<String, Object?>> bodies = [];

  Future<void> _record(String call, [Map<String, Object?>? body]) async {
    if (failWith case final status?) {
      throw ApiException(
        message: 'refused',
        statusCode: status == 0 ? null : status,
        problem: null,
      );
    }
    calls.add(call);
    if (body != null) {
      bodies.add(body);
    }
  }

  @override
  Future<bool> canBeReached() async => reachable;

  @override
  Future<ScoreSet> putSet(String setId, Map<String, Object?> writeSet) async {
    await _record('put $setId', writeSet);
    return ScoreSet(
      id: setId,
      title: '',
      description: '',
      entries: const [],
      sharedWith: const [],
      isOwner: true,
      lastChangedAt: DateTime.utc(2026),
    );
  }

  @override
  Future<void> deleteSet(String setId) => _record('delete $setId');

  @override
  Future<({SetEntry entry, int? position})> putEntry(
    String setId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    await _record('put $setId/$entryId', writeEntry);
    return (
      entry: SetEntry(
        id: entryId,
        scoreId: null,
        description: '',
        transposition: 0,
      ),
      position: null,
    );
  }

  @override
  Future<void> deleteEntry(String setId, String entryId) =>
      _record('delete $setId/$entryId');

  @override
  Future<ScoreViewSettings> putEntryView(
    String setId,
    String entryId,
    Map<String, Object?> writeView,
  ) async {
    await _record('view $setId/$entryId', writeView);
    return const ScoreViewSettings.defaultView();
  }
}

void main() {
  late Databases databases;
  late PreviousVersionStore previous;
  late OwedChangesStore owed;
  late _SetsApi sets;

  setUp(() async {
    databases = await Databases.inMemory();
    previous = PreviousVersionStore(
      data: databases.data,
      openDocuments: databases.openPreviousDocuments,
    );
    owed = OwedChangesStore(client: databases.data);
    sets = _SetsApi();
  });

  Future<void> takeOver() =>
      TakeOverOwedChanges(previous: previous, owed: owed).action(null);

  Future<void> send() => SendOwedChanges(
    owed: owed,
    sets: sets,
    collections: CollectionsApi(clientFactory: testClientFactory()),
    logger: Logger('test'),
  ).action(null);

  Map<String, Object?> masterSet({
    String id = 'set',
    String? pendingChange,
    List<Map<String, Object?>> pendingEntries = const [],
    List<String> pendingViews = const [],
    String? deletedAt,
  }) => {
    'id': id,
    'title': 'Gig',
    'description': 'Friday',
    'shared_with': ['band@example.com'],
    'is_owner': true,
    'last_changed_at': '2026-10-01T00:00:00.000Z',
    'deleted_at': deletedAt,
    'entries': [
      {
        'id': 'first',
        'score_id': 'a',
        'description': 'Opener',
        'transposition': 0,
        'view': {'transposition': 0, 'hidden_parts': <String>[], 'zoom': 1.0},
      },
      {
        'id': 'second',
        'score_id': 'b',
        'description': 'Ballad',
        'transposition': -2,
        'view': {
          'transposition': -2,
          'hidden_parts': ['P2'],
          'zoom': 1.5,
        },
      },
    ],
    'pending_change': pendingChange,
    'pending_entries': pendingEntries,
    'pending_views': pendingViews,
  };

  test('what the previous version still owed is sent once', () async {
    await previous.putRecord(
      'sets',
      'set',
      masterSet(
        pendingChange: 'write',
        pendingEntries: [
          {'id': 'gone', 'action': 'delete'},
          {'id': 'second', 'action': 'write'},
        ],
        pendingViews: ['second'],
      ),
    );

    await takeOver();
    await send();
    await takeOver();
    await send();

    expect(sets.calls, [
      'put set',
      'delete set/gone',
      'put set/second',
      'view set/second',
    ]);
    expect(sets.bodies, [
      {
        'title': 'Gig',
        'description': 'Friday',
        'shared_with': ['band@example.com'],
      },
      {
        'score_id': 'b',
        'description': 'Ballad',
        'transposition': -2,
        'position': 1,
      },
      {
        'transposition': -2,
        'hidden_parts': ['P2'],
        'zoom': 1.5,
      },
    ]);
    expect(await owed.getAll(), isEmpty);
  });

  test('a set deleted here is deleted on the server and not kept', () async {
    await previous.putRecord(
      'sets',
      'set',
      masterSet(
        pendingChange: 'delete',
        deletedAt: '2026-10-02T00:00:00.000Z',
      ),
    );

    await takeOver();
    await send();

    expect(sets.calls, ['delete set']);
    expect(await previous.records('sets'), isEmpty);
  });

  test('a set that owes nothing is left as it is', () async {
    await previous.putRecord('sets', 'set', masterSet());

    await takeOver();
    await send();

    expect(sets.calls, isEmpty);
    expect(await owed.getAll(), isEmpty);
    expect(
      (await previous.records('sets')).single['last_changed_at'],
      '2026-10-01T00:00:00.000Z',
    );
  });

  test('a set that owes something is fetched again by the next sync', () async {
    await previous.putRecord('sets', 'set', masterSet(pendingChange: 'write'));

    await takeOver();

    expect(
      DateTime.parse(
        (await previous.records('sets')).single['last_changed_at']! as String,
      ).isBefore(DateTime.utc(2000)),
      isTrue,
    );
  });

  test('nothing is sent while the server cannot be reached', () async {
    await previous.putRecord('sets', 'set', masterSet(pendingChange: 'write'));
    await takeOver();
    sets.reachable = false;

    await send();

    expect(sets.calls, isEmpty);
    expect(await owed.getAll(), hasLength(1));
  });

  test('what failed to arrive is tried again on the next sync', () async {
    await previous.putRecord('sets', 'set', masterSet(pendingChange: 'write'));
    await takeOver();

    sets.failWith = 0;
    await send();
    expect(await owed.getAll(), hasLength(1));

    sets.failWith = null;
    await send();
    expect(sets.calls, ['put set']);
    expect(await owed.getAll(), isEmpty);
  });

  test(
    'what the server refuses is given up rather than tried forever',
    () async {
      await previous.putRecord(
        'sets',
        'set',
        masterSet(pendingChange: 'write'),
      );
      await takeOver();

      sets.failWith = 403;
      await send();

      expect(await owed.getAll(), isEmpty);
    },
  );
}
