import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/config.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';

void main() {
  CollectionsApi answering(Object body, {int status = 200}) => CollectionsApi(
    clientFactory: ApiClientFactory(
      config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
      inner: MockClient(
        (_) async => http.Response(
          jsonEncode(body),
          status,
          headers: {
            'content-type': status < 300
                ? 'application/json'
                : 'application/problem+json',
          },
        ),
      ),
      authToken: () async => 'a-token',
    ),
  );

  test('a piece already in the collection says which entry has it', () async {
    final api = answering(status: 409, {
      'type': 'about:blank',
      'title': 'Conflict',
      'status': 409,
      'detail': 'already in the collection',
      'instance': 'urn:uuid:00000000-0000-0000-0000-000000000000',
      'errorCode': 'score_already_in_collection',
      'entryId': 'the-entry',
    });

    await expectLater(
      api.putEntry('the-collection', 'new-entry', {
        'score_id': 'the-score',
        'description': '',
        'transposition': 0,
      }),
      throwsA(
        isA<ScoreAlreadyInCollectionException>().having(
          (error) => error.entryId,
          'entryId',
          'the-entry',
        ),
      ),
    );
  });

  test('a collection handed over is not ours', () async {
    final api = answering({
      ..._collection,
      'entries': [_entry(scoreId: 'score-1', description: '')],
    });

    final collection = (await api.getCollection('c1'))!;
    expect(collection.isOwner, isFalse);
    expect(collection.entries.single.scoreId, 'score-1');
    expect(collection.entries.single.title, 'Zoals in het boek');
  });

  CollectionsApi talkingTo(
    Future<http.Response> Function(http.Request) answer,
  ) => CollectionsApi(
    clientFactory: ApiClientFactory(
      config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
      inner: MockClient(answer),
      authToken: () async => 'a-token',
    ),
  );

  final changedAt = DateTime.utc(2026, 9);
  final collection = Collection(
    id: 'c1',
    title: 'The Real Book',
    description: '',
    entries: const [],
    sharedWith: const [],
    isOwner: false,
    canEdit: false,
    lastChangedAt: changedAt,
    hasCover: true,
  );

  test('a collection says whether it has a cover, and nothing more', () async {
    final api = answering({..._collection, 'has_cover': true});

    expect((await api.getCollection('c1'))!.hasCover, isTrue);
  });

  test('a cover is handed over as the image it is, with its tag', () async {
    final image = Uint8List.fromList(const [0xFF, 0xD8, 0xFF, 1, 2, 3]);
    late http.Request asked;
    final api = talkingTo((request) async {
      asked = request;
      return http.Response.bytes(
        image,
        200,
        headers: {'content-type': 'image/jpeg', 'etag': '"abc"'},
      );
    });

    final cover = (await api.getCover(collection))!;

    expect(cover.image, image);
    expect(cover.etag, '"abc"');
    expect(cover.collectionLastChangedAt, changedAt);
    expect(asked.url.path, '/collections/c1/cover');
    expect(asked.headers.containsKey('If-None-Match'), isFalse);
  });

  test('a cover that is kept is asked about with its tag, and is the answer '
      'while it holds', () async {
    final kept = CollectionCover(
      image: Uint8List.fromList(const [1, 2, 3]),
      etag: '"abc"',
      collectionLastChangedAt: DateTime.utc(2026, 8),
    );
    late http.Request asked;
    final api = talkingTo((request) async {
      asked = request;
      return http.Response('', 304, headers: {'etag': '"abc"'});
    });

    final cover = (await api.getCover(collection, kept: kept))!;

    expect(asked.headers['If-None-Match'], '"abc"');
    expect(cover.image, kept.image);
    expect(cover.etag, '"abc"');
    expect(
      cover.collectionLastChangedAt,
      changedAt,
      reason: 'it is now known to be the one for the collection as it stands',
    );
  });

  test('a collection without a cover has no image to hand over', () async {
    final api = answering(status: 404, {
      'type': 'about:blank',
      'title': 'Not Found',
      'status': 404,
      'detail': 'the collection has no cover',
      'instance': 'urn:uuid:00000000-0000-0000-0000-000000000000',
      'errorCode': 'collection_cover_not_found',
    });

    expect(await api.getCover(collection), isNull);
  });

  test(
    'a cover is sent as the kind of image it is, and answered with its tag',
    () async {
      late http.Request sent;
      final api = talkingTo((request) async {
        sent = request;
        return http.Response('', 204, headers: {'etag': '"abc"'});
      });

      final image = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
      final etag = await api.putCover('c1', CollectionCover.png, image);

      expect(sent.method, 'PUT');
      expect(sent.headers['content-type'], startsWith('image/png'));
      expect(sent.bodyBytes, image);
      expect(etag, '"abc"');
    },
  );

  test('taking a cover off is answered with nothing', () async {
    final api = talkingTo((request) async => http.Response('', 204));

    await api.deleteCover('c1');
  });

  test(
    'a collection deleted with its scores asks for them, and is told which '
    'went and which stayed',
    () async {
      late http.Request sent;
      final api = talkingTo((request) async {
        sent = request;
        return http.Response(
          jsonEncode({
            'deleted': ['00000000-0000-0000-0000-000000000001'],
            'kept': ['00000000-0000-0000-0000-000000000002'],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final scores = await api.deleteCollectionWithItsScores(
        '00000000-0000-0000-0000-0000000000c1',
      );

      expect(sent.method, 'DELETE');
      expect(sent.url.queryParameters['With-Scores'], 'true');
      expect(scores.deleted, ['00000000-0000-0000-0000-000000000001']);
      expect(scores.kept, ['00000000-0000-0000-0000-000000000002']);
    },
  );

  test(
    'a collection deleted on its own does not ask for its scores',
    () async {
      late http.Request sent;
      final api = talkingTo((request) async {
        sent = request;
        return http.Response('', 204);
      });

      await api.deleteCollection('00000000-0000-0000-0000-0000000000c1');

      expect(sent.method, 'DELETE');
      expect(sent.url.queryParameters['With-Scores'], isNot('true'));
    },
  );

  test('a collection deleted there is listed as only its id', () async {
    final api = answering([
      _collection,
      {'id': 'c2', 'deleted_at': '2026-09-01T00:00:00Z'},
    ]);

    final changes = await api.listChanges(since: DateTime.utc(1970));

    expect(changes.changed.single.id, 'c1');
    expect(changes.deleted.single.id, 'c2');
    expect(changes.deleted.single.deletedAt, DateTime.utc(2026, 9));
  });
}

final _collection = {
  'id': 'c1',
  'title': 'The Real Book',
  'description': '',
  'entries': <Object>[],
  'shared_with': <String>[],
  'is_owner': false,
  'can_edit': false,
  'last_changed_at': '2026-09-01T00:00:00Z',
  'has_cover': false,
  'is_favourite': false,
};

Map<String, Object?> _entry({
  required String? scoreId,
  required String description,
}) => {
  'id': 'e1',
  'score_id': scoreId,
  'title': 'Zoals in het boek',
  'description': description,
  'transposition': 0,
  'view': {'transposition': 0, 'hidden_parts': <String>[], 'zoom': 1},
};
