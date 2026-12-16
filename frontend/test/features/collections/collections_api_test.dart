import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/config.dart';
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

  test(
    'a public collection says it is, and that it is not shared with us',
    () async {
      final api = answering({
        ..._collection,
        'is_public': true,
        'is_shared_with_caller': false,
      });

      final collection = (await api.getCollection('c1'))!;
      expect(collection.isPublic, isTrue);
      expect(collection.isSharedWithCaller, isFalse);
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
  'is_public': false,
  'is_shared_with_caller': true,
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
