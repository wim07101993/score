import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:score/features/scores/behaviours/delete_score.dart';
import 'package:score/features/scores/behaviours/get_music_xml.dart';
import 'package:score/features/scores/behaviours/get_score.dart';
import 'package:score/features/scores/behaviours/mark_score_viewed.dart';
import 'package:score/features/scores/behaviours/save_score_metadata.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/behaviours/upload_score.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_metadata.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/notifiers/is_syncing_scores_notifier.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/sync/behaviours/syncer.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/server_unreachable_exception.dart';

import '../../test_api.dart';
import '../../test_auth.dart';
import '../../test_stores.dart';

class _Api() extends ScoresApi {
  this : super(clientFactory: testClientFactory());

  List<Score> answers = [];

  List<DeletedEntity> gone = [];

  final List<String> deleted = [];

  ApiException? deleteRefusal;

  final Map<String, Score> scores = {};

  bool uploadsFail = false;

  final Map<String, String> uploaded = {};

  final List<DateTime> since = [];

  bool reachable = true;

  bool readBackFails = false;

  String document = '<new/>';

  bool documentsFail = false;

  final List<ScoreMetadata> corrected = [];

  /// What each correction in [corrected] said it started from.
  final List<ScoreMetadata> correctedFrom = [];

  @override
  Future<bool> canBeReached() async => reachable;

  @override
  Future<SyncChanges<Score>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async {
    this.since.add(since);
    return (changed: answers, deleted: gone);
  }

  @override
  Future<void> deleteScore(String scoreId) async {
    if (deleteRefusal case final refusal?) {
      throw refusal;
    }
    deleted.add(scoreId);
  }

  @override
  Future<Score?> getScore(String scoreId) async {
    if (readBackFails) {
      throw ApiException(message: 'forbidden', statusCode: 403, problem: null);
    }
    return scores[scoreId];
  }

  @override
  Future<String?> getScoreMusicXml(String scoreId) async {
    if (documentsFail) {
      throw ApiException(
        message: 'nothing answered',
        statusCode: null,
        problem: null,
      );
    }
    return document;
  }

  @override
  Future<Score> putScoreMetadata(
    String scoreId,
    ScoreMetadata metadata, {
    required ScoreMetadata before,
  }) async {
    corrected.add(metadata);
    correctedFrom.add(before);
    return scores[scoreId]!;
  }

  @override
  Future<void> putScore(String scoreId, String musicXml) async {
    if (uploadsFail) {
      throw ApiException(
        message: 'nothing answered',
        statusCode: null,
        problem: null,
      );
    }
    uploaded[scoreId] = musicXml;
  }
}

class _Scores({
  required final Stores store,
  required final _Api api,
}) {
  late final _cacheScore = CacheScore(db: store.scores);
  late final _cacheMusicXml = CacheMusicXml(files: store.documents);
  late final _getScore = GetScore(
    api: api,
    db: store.scores,
    cache: _cacheScore,
  );

  Future<void> sync() async => await SyncScores(
    logger: Logger('test'),
    authNotifier: await signedIn(),
    isSyncing: IsSyncingScoresNotifier(),
    db: store.scores,
    api: api,
    syncDates: store.syncDates,
    documents: store.documents,
  ).action(null);

  Future<void> delete(String scoreId) => DeleteScore(
    api: api,
    db: store.scores,
    documents: store.documents,
  ).action(scoreId, null);

  Future<Score?> getScore(String scoreId) => _getScore.action(scoreId, null);

  Future<String?> getMusicXml(String scoreId) => GetMusicXml(
    logger: Logger('test'),
    files: store.documents,
    db: store.scores,
    api: api,
    cache: _cacheMusicXml,
  ).action(scoreId, null);

  Future<void> markViewed(String scoreId) => MarkScoreViewed(
    store: store.scores,
    getScore: _getScore,
  ).action(scoreId, null);

  Future<Score> saveMetadata(
    String scoreId,
    ScoreMetadata metadata, {
    ScoreMetadata before = const ScoreMetadata(),
  }) =>
      SaveScoreMetadata(
        logger: Logger('test'),
        api: api,
        db: store.scores,
        cacheMusicXml: _cacheMusicXml,
      ).action(
        SaveScoreMetadataParams(
          scoreId: scoreId,
          metadata: metadata,
          before: before,
        ),
        null,
      );

  Future<void> upload(String scoreId, String musicXml) => UploadScore(
    logger: Logger('test'),
    api: api,
    cacheScore: _cacheScore,
    cacheMusicXml: _cacheMusicXml,
  ).action((scoreId, musicXml), null);
}

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

const _musicXml = '''
<score-partwise version="4.0">
  <work><work-title>Après un rêve</work-title></work>
  <identification><creator type="composer">Gabriel Fauré</creator></identification>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
  <part id="P1"><measure number="1"/></part>
</score-partwise>
''';

void main() {
  group('a sync', () {
    test('keeps what only this device knows about a score', () async {
      final store = await Stores.inMemory();
      final viewed = DateTime.utc(2026, 3);
      await store.scores.putAll([
        Score(
          id: 'abc',
          lastChangedAt: DateTime.utc(2026),
          lastViewedAt: viewed,
        ),
      ]);
      final api = _Api()
        ..answers = [Score(id: 'abc', lastChangedAt: DateTime.utc(2026, 2))];

      await _Scores(store: store, api: api).sync();

      final kept = await store.scores.get('abc');
      expect(kept!.lastChangedAt, DateTime.utc(2026, 2));
      expect(kept.lastViewedAt, viewed);
    });

    test('starts where the newest change the last one heard of was', () async {
      final store = await Stores.inMemory();
      final api = _Api()
        ..answers = [
          Score(id: 'a', lastChangedAt: DateTime.utc(2026)),
          Score(id: 'b', lastChangedAt: DateTime.utc(2026, 2)),
        ];
      final scores = _Scores(store: store, api: api);

      await scores.sync();
      api.answers = [];
      await scores.sync();
      await scores.sync();

      const overlap = Syncer.overlap;
      expect(api.since, [
        beginningOfTime.subtract(overlap),
        DateTime.utc(2026, 2).subtract(overlap),
        DateTime.utc(2026, 2).subtract(overlap),
      ]);
    });

    test('is not moved by a score stored on its own', () async {
      final store = await Stores.inMemory();
      final api = _Api()
        ..answers = [Score(id: 'listed', lastChangedAt: DateTime.utc(2026))];
      final scores = _Scores(store: store, api: api);
      await scores.sync();

      await store.scores.putAll([
        Score(id: 'opened', lastChangedAt: DateTime.utc(2026, 6)),
      ]);
      api.answers = [];
      await scores.sync();

      expect(
        api.since.last,
        DateTime.utc(2026).subtract(Syncer.overlap),
      );
    });
  });

  group('a sync told a score was deleted', () {
    test('takes it off this device, with its document', () async {
      final store = await Stores.inMemory();
      await store.scores.putAll([
        Score(id: 'gone', lastChangedAt: DateTime.utc(2026)),
        Score(id: 'kept', lastChangedAt: DateTime.utc(2026)),
      ]);
      await store.documents.write('gone', '<gone/>');
      await store.documents.write('kept', '<kept/>');
      final api = _Api()
        ..gone = [DeletedEntity(id: 'gone', deletedAt: DateTime.utc(2026, 2))];

      await _Scores(store: store, api: api).sync();

      expect(await store.scores.get('gone'), isNull);
      expect(await store.documents.read('gone'), isNull);
      expect(await store.scores.get('kept'), isNotNull);
      expect(await store.documents.read('kept'), '<kept/>');
    });

    test('moves on past when it was deleted', () async {
      final store = await Stores.inMemory();
      final api = _Api()
        ..gone = [DeletedEntity(id: 'gone', deletedAt: DateTime.utc(2026, 2))];
      final scores = _Scores(store: store, api: api);

      await scores.sync();
      api.gone = [];
      await scores.sync();

      expect(api.since.last, DateTime.utc(2026, 2).subtract(Syncer.overlap));
    });

    test('forgets a document whose score was gone already', () async {
      final store = await Stores.inMemory();
      await store.documents.write('left-behind', '<old/>');

      await _Scores(store: store, api: _Api()).sync();

      expect(await store.documents.read('left-behind'), isNull);
    });
  });

  group('deleting a score', () {
    Future<Stores> storeHolding() async {
      final store = await Stores.inMemory();
      await store.scores.put(
        Score(id: 'abc', lastChangedAt: DateTime.utc(2026)),
      );
      await store.documents.write('abc', '<held/>');
      return store;
    }

    test('deletes it on the server, and then on this device', () async {
      final store = await storeHolding();
      final api = _Api();

      await _Scores(store: store, api: api).delete('abc');

      expect(api.deleted, ['abc']);
      expect(await store.scores.get('abc'), isNull);
      expect(await store.documents.read('abc'), isNull);
    });

    test('without a network says so, and removes nothing', () async {
      final store = await storeHolding();
      final api = _Api()..reachable = false;

      await expectLater(
        _Scores(store: store, api: api).delete('abc'),
        throwsA(isA<ServerUnreachableException>()),
      );

      expect(api.deleted, isEmpty);
      expect(await store.scores.get('abc'), isNotNull);
      expect(await store.documents.read('abc'), '<held/>');
    });

    test('that is in a set removes nothing', () async {
      final store = await storeHolding();
      final api = _Api()
        ..deleteRefusal = ScoreInUseException(
          sets: ['Friday'],
          collections: [],
          otherSets: 0,
          otherCollections: 0,
          problem: null,
        );

      await expectLater(
        _Scores(store: store, api: api).delete('abc'),
        throwsA(isA<ScoreInUseException>()),
      );

      expect(await store.scores.get('abc'), isNotNull);
      expect(await store.documents.read('abc'), '<held/>');
    });
  });

  group('a score that is not on this device', () {
    test('is fetched, and kept for next time', () async {
      final store = await Stores.inMemory();
      final api = _Api()
        ..scores['abc'] = Score(id: 'abc', lastChangedAt: DateTime.utc(2026));

      expect(
        (await _Scores(store: store, api: api).getScore('abc'))?.id,
        'abc',
      );
      await _settle();

      expect(await store.scores.get('abc'), isNotNull);
    });

    test('keeps when it was opened, however the caching lands', () async {
      final store = await Stores.inMemory();
      final api = _Api()
        ..scores['abc'] = Score(id: 'abc', lastChangedAt: DateTime.utc(2026));

      await _Scores(store: store, api: api).markViewed('abc');
      await _settle();

      expect((await store.scores.get('abc'))!.lastViewedAt, isNotNull);
    });
  });

  group('a document', () {
    test('that is on this device is read from it', () async {
      final store = await Stores.inMemory();
      await store.documents.write('abc', '<held/>');

      expect(
        await _Scores(store: store, api: _Api()).getMusicXml('abc'),
        '<held/>',
      );
    });

    test('that is not is fetched, and kept for next time', () async {
      final store = await Stores.inMemory();

      expect(
        await _Scores(store: store, api: _Api()).getMusicXml('abc'),
        '<new/>',
      );
      await _settle();

      expect(await store.documents.read('abc'), '<new/>');
    });

    test(
      'of a score that has not changed since is read from the device',
      () async {
        final store = await Stores.inMemory();
        await store.documents.write('abc', '<held/>');
        await store.scores.put(
          Score(
            id: 'abc',
            lastChangedAt: DateTime.utc(2026, 5),
            fileLastChangedAt: DateTime.utc(2026, 5),
          ),
        );

        expect(
          await _Scores(store: store, api: _Api()).getMusicXml('abc'),
          '<held/>',
        );
      },
    );

    test('of a score that changed since is fetched again, and kept', () async {
      final store = await Stores.inMemory();
      await store.documents.write('abc', '<held/>');
      await store.scores.put(
        Score(
          id: 'abc',
          lastChangedAt: DateTime.utc(2026, 6),
          fileLastChangedAt: DateTime.utc(2026, 5),
        ),
      );
      final scores = _Scores(store: store, api: _Api());

      expect(await scores.getMusicXml('abc'), '<new/>');
      await _settle();

      expect(await store.documents.read('abc'), '<new/>');
      final kept = await store.scores.get('abc');
      expect(kept!.fileLastChangedAt, DateTime.utc(2026, 6));
      expect(kept.fileIsUpToDate, isTrue);
    });

    test('nobody knows the age of is fetched again', () async {
      final store = await Stores.inMemory();
      await store.documents.write('abc', '<held/>');
      await store.scores.put(
        Score(id: 'abc', lastChangedAt: DateTime.utc(2026)),
      );

      expect(
        await _Scores(store: store, api: _Api()).getMusicXml('abc'),
        '<new/>',
      );
    });

    test(
      'of a score that changed since is read from the device offline',
      () async {
        final store = await Stores.inMemory();
        await store.documents.write('abc', '<held/>');
        await store.scores.put(
          Score(
            id: 'abc',
            lastChangedAt: DateTime.utc(2026, 6),
            fileLastChangedAt: DateTime.utc(2026, 5),
          ),
        );

        for (final api in [
          _Api()..reachable = false,
          _Api()..documentsFail = true,
        ]) {
          expect(
            await _Scores(store: store, api: api).getMusicXml('abc'),
            '<held/>',
          );
        }
        await _settle();
        expect(await store.documents.read('abc'), '<held/>');
      },
    );
  });

  group('a correction of what a score says about itself', () {
    const metadata = ScoreMetadata(
      workTitle: 'Après un rêve',
      composers: ['Gabriel Fauré'],
      tags: ['mélodie'],
    );

    Future<Stores> storeHolding() async {
      final store = await Stores.inMemory();
      await store.documents.write('abc', '<old/>');
      await store.scores.put(
        Score(
          id: 'abc',
          lastChangedAt: DateTime.utc(2026, 5),
          fileLastChangedAt: DateTime.utc(2026, 5),
          lastViewedAt: DateTime.utc(2026, 5, 2),
        ),
      );
      return store;
    }

    _Api apiAnswering() => _Api()
      ..document = '<corrected/>'
      ..scores['abc'] = Score(
        id: 'abc',
        lastChangedAt: DateTime.utc(2026, 6),
        work: const Work(title: 'Après un rêve'),
        tags: ['mélodie'],
      );

    test('is sent, and kept with the document it changed', () async {
      final store = await storeHolding();
      final api = apiAnswering();

      const before = ScoreMetadata(workTitle: 'Après un rêve (Page 1)');
      final saved = await _Scores(store: store, api: api).saveMetadata(
        'abc',
        metadata,
        before: before,
      );

      expect(api.corrected, [metadata]);
      expect(api.correctedFrom, [
        before,
      ], reason: 'what it started from is sent');
      expect(saved.title, 'Après un rêve');
      expect(await store.documents.read('abc'), '<corrected/>');
      final kept = await store.scores.get('abc');
      expect(kept!.title, 'Après un rêve');
      expect(kept.tags, ['mélodie']);
      expect(kept.lastViewedAt, DateTime.utc(2026, 5, 2));
      expect(kept.fileIsUpToDate, isTrue);
    });

    test(
      'whose document cannot be fetched leaves it to be fetched later',
      () async {
        final store = await storeHolding();
        final api = apiAnswering()..documentsFail = true;

        await _Scores(store: store, api: api).saveMetadata('abc', metadata);

        expect(await store.documents.read('abc'), '<old/>');
        final kept = await store.scores.get('abc');
        expect(kept!.title, 'Après un rêve');
        expect(kept.fileIsUpToDate, isFalse);
      },
    );

    test('while the server cannot be reached is refused', () async {
      final store = await storeHolding();
      final api = apiAnswering()..reachable = false;

      await expectLater(
        _Scores(store: store, api: api).saveMetadata('abc', metadata),
        throwsA(isA<ServerUnreachableException>()),
      );

      expect(api.corrected, isEmpty);
      expect(
        (await store.scores.get('abc'))!.lastChangedAt,
        DateTime.utc(2026, 5),
      );
      expect(await store.documents.read('abc'), '<old/>');
    });
  });

  group('an upload', () {
    test('is read back the way the server has it', () async {
      final store = await Stores.inMemory();
      final api = _Api()
        ..scores['abc'] = Score(
          id: 'abc',
          lastChangedAt: DateTime.utc(2026, 5),
          work: const Work(title: 'As the server read it'),
        );

      await _Scores(store: store, api: api).upload('abc', _musicXml);
      await _settle();

      expect(api.uploaded['abc'], _musicXml);
      expect(await store.documents.read('abc'), _musicXml);
      expect((await store.scores.get('abc'))!.title, 'As the server read it');
    });

    test('of a file that is not a score is refused before anything', () async {
      final store = await Stores.inMemory();
      final api = _Api();

      await expectLater(
        _Scores(store: store, api: api).upload('abc', 'not a score'),
        throwsA(anything),
      );
      await _settle();

      expect(api.uploaded, isEmpty);
      expect(await store.documents.read('abc'), isNull);
      expect(await store.scores.get('abc'), isNull);
    });

    test('that does not get through leaves nothing behind', () async {
      final store = await Stores.inMemory();
      final api = _Api()..uploadsFail = true;

      await expectLater(
        _Scores(store: store, api: api).upload('abc', _musicXml),
        throwsA(isA<ApiException>()),
      );
      await _settle();

      expect(await store.scores.get('abc'), isNull);
      expect(await store.documents.read('abc'), isNull);
    });

    test('while the server cannot be reached is refused', () async {
      final store = await Stores.inMemory();
      final api = _Api()..reachable = false;

      await expectLater(
        _Scores(store: store, api: api).upload('abc', _musicXml),
        throwsA(isA<ServerUnreachableException>()),
      );
      await _settle();

      expect(api.uploaded, isEmpty);
      expect(await store.scores.get('abc'), isNull);
    });

    test('that cannot be read back is kept as the file says', () async {
      final store = await Stores.inMemory();
      final api = _Api()..readBackFails = true;

      await _Scores(store: store, api: api).upload('abc', _musicXml);
      await _settle();

      expect(api.uploaded['abc'], _musicXml);
      expect((await store.scores.get('abc'))!.title, 'Après un rêve');
      expect(await store.documents.read('abc'), _musicXml);
    });
  });
}
