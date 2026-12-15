import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/config.dart';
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
  });

  test('a collection says which cover it has', () async {
    final api = answering({
      ..._collection,
      'cover': {'media_type': 'image/png', 'digest': _digest},
    });

    final collection = (await api.getCollection('c1'))!;
    expect(
      collection.cover,
      const CollectionCover(digest: _digest, mediaType: CollectionCover.png),
    );
  });

  test('a collection without a cover has none', () async {
    final api = answering(_collection);

    expect((await api.getCollection('c1'))!.cover, isNull);
  });

  test('a cover is handed over as the image it is', () async {
    final image = Uint8List.fromList(const [0xFF, 0xD8, 0xFF, 1, 2, 3]);
    late http.Request asked;
    final api = CollectionsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((request) async {
          asked = request;
          return http.Response.bytes(
            image,
            200,
            headers: {'content-type': 'image/jpeg'},
          );
        }),
        authToken: () async => 'a-token',
      ),
    );

    expect(await api.getCover('c1'), image);
    expect(asked.url.path, '/collections/c1/cover');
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

    expect(await api.getCover('c1'), isNull);
  });

  test('a cover is sent as the kind of image it is', () async {
    late http.Request sent;
    final api = CollectionsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((request) async {
          sent = request;
          return http.Response(
            jsonEncode({
              ..._collection,
              'is_owner': true,
              'cover': {'media_type': 'image/png', 'digest': _digest},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        authToken: () async => 'a-token',
      ),
    );

    final image = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    final saved = await api.putCover('c1', CollectionCover.png, image);

    expect(sent.method, 'PUT');
    expect(sent.headers['content-type'], startsWith('image/png'));
    expect(sent.bodyBytes, image);
    expect(saved.cover?.digest, _digest);
  });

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

const _digest =
    '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08';

final _collection = {
  'id': 'c1',
  'title': 'The Real Book',
  'description': '',
  'entries': <Object>[],
  'shared_with': <String>[],
  'is_owner': false,
  'last_changed_at': '2026-09-01T00:00:00Z',
};

Map<String, Object?> _entry({
  required String? scoreId,
  required String description,
}) => {
  'id': 'e1',
  'score_id': scoreId,
  'description': description,
  'transposition': 0,
  'view': {'transposition': 0, 'hidden_parts': <String>[], 'zoom': 1},
};
