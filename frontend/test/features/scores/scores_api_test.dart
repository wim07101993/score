import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/config.dart';
import 'package:score/features/scores/models/score_metadata.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';

ScoresApi _apiAnswering(http.Response Function(http.Request) answer) =>
    ScoresApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((request) async => answer(request)),
        authToken: () async => 'a-token',
      ),
    );

http.Response _json(Object body, int status, {String? contentType}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': contentType ?? 'application/json'},
    );

Map<String, Object?> _problem(String errorCode, int status) => {
  'type': 'about:blank',
  'title': 'Conflict',
  'status': status,
  'detail': 'the score is in a set or a collection',
  'instance': 'urn:uuid:00000000-0000-0000-0000-000000000000',
  'errorCode': errorCode,
};

void main() {
  group('the changes to the scores', () {
    test('are asked for with the scores that were deleted', () async {
      late http.Request sent;
      final api = _apiAnswering((request) {
        sent = request;
        return _json(<Object>[], 200);
      });

      await api.listChanges(since: DateTime.utc(2026));

      expect(sent.method, 'GET');
      expect(sent.url.path, '/scores');
      expect(sent.url.queryParameters['Include-Deleted'], 'true');
    });

    test('say which scores were deleted', () async {
      final api = _apiAnswering(
        (_) => _json([
          {
            'id': 'b0b0b0b0-0000-4000-8000-000000000001',
            'work': {'title': 'Après un rêve', 'number': ''},
            'movement': {'title': '', 'number': ''},
            'creators': {'composers': <String>[], 'lyricists': <String>[]},
            'languages': <String>[],
            'instruments': <String>[],
            'last_changed_at': '2026-02-01T00:00:00Z',
            'tags': <String>[],
            'copyright': '',
            'genres': <String>[],
            'is_favourite': true,
          },
          {
            'id': 'b0b0b0b0-0000-4000-8000-000000000002',
            'deleted_at': '2026-03-01T00:00:00Z',
          },
        ], 200),
      );

      final changes = await api.listChanges(since: DateTime.utc(2026));

      expect(changes.changed.map((score) => score.id), [
        'b0b0b0b0-0000-4000-8000-000000000001',
      ]);
      expect(changes.deleted.map((gone) => gone.id), [
        'b0b0b0b0-0000-4000-8000-000000000002',
      ]);
      expect(changes.deleted.single.deletedAt, DateTime.utc(2026, 3));
    });
  });

  group('deleting a score', () {
    test('is sent as a delete of the score', () async {
      late http.Request sent;
      final api = _apiAnswering((request) {
        sent = request;
        return http.Response('', 204);
      });

      await api.deleteScore('b0b0b0b0-0000-4000-8000-000000000001');

      expect(sent.method, 'DELETE');
      expect(sent.url.path, '/scores/b0b0b0b0-0000-4000-8000-000000000001');
    });

    test('that is gone already is what was asked for', () async {
      final api = _apiAnswering(
        (_) => _json(
          _problem('score_not_found', 404),
          404,
          contentType: 'application/problem+json',
        ),
      );

      await api.deleteScore('b0b0b0b0-0000-4000-8000-000000000001');
    });

    test('that is in use is refused, saying where it is', () async {
      final api = _apiAnswering(
        (_) => _json(
          {
            ..._problem('score_in_use', 409),
            'usedInSets': [
              {'id': 'b0b0b0b0-0000-4000-8000-000000000003', 'title': 'Friday'},
            ],
            'usedInCollections': [
              {
                'id': 'b0b0b0b0-0000-4000-8000-000000000004',
                'title': 'Standards',
              },
            ],
            'usedInOtherSets': 2,
          },
          409,
          contentType: 'application/problem+json',
        ),
      );

      await expectLater(
        api.deleteScore('b0b0b0b0-0000-4000-8000-000000000001'),
        throwsA(
          isA<ScoreInUseException>().having(
            (refusal) => refusal.toString(),
            'message',
            'This score is in the set "Friday", the collection "Standards" and'
                ' 2 sets of other people. Take it out of those before deleting'
                ' it.',
          ),
        ),
      );
    });
  });

  test('a score file is read as the UTF-8 it was uploaded as', () async {
    const musicXml = '<work-title>Jésus le Christ</work-title>';
    final api = ScoresApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient(
          (_) async => http.Response.bytes(
            utf8.encode(musicXml),
            200,
            headers: {'content-type': 'application/vnd.recordare.musicxml'},
          ),
        ),
        authToken: () async => 'a-token',
      ),
    );

    expect(await api.getScoreMusicXml('jesus'), musicXml);
  });

  group('the copyright of a score', () {
    Map<String, Object?> score({required String copyright}) => {
      'id': 'b0b0b0b0-0000-4000-8000-000000000001',
      'work': {'title': 'Après un rêve', 'number': ''},
      'movement': {'title': '', 'number': ''},
      'creators': {'composers': <String>[], 'lyricists': <String>[]},
      'languages': <String>[],
      'instruments': <String>[],
      'last_changed_at': '2026-02-01T00:00:00Z',
      'tags': <String>[],
      'copyright': copyright,
      'genres': ['Mélodie'],
      'is_favourite': false,
    };

    test('is read from the server', () async {
      final api = _apiAnswering(
        (_) => _json([score(copyright: '© 1878 Hamelle')], 200),
      );

      final changes = await api.listChanges(since: DateTime.utc(2026));

      expect(changes.changed.single.copyright, '© 1878 Hamelle');
      expect(changes.changed.single.genres, ['Mélodie']);
    });

    for (final (name, copyright) in [
      ('is sent', '© 1878 Hamelle'),
      ('is sent as none when there is none', ''),
    ]) {
      test(name, () async {
        late Map<String, Object?> sent;
        final api = _apiAnswering((request) {
          sent = jsonDecode(request.body) as Map<String, Object?>;
          return _json(score(copyright: copyright), 200);
        });

        await api.putScoreMetadata(
          'b0b0b0b0-0000-4000-8000-000000000001',
          ScoreMetadata(
            copyright: copyright,
            languages: const ['nl', 'de'],
            genres: const ['Mélodie', 'Romantic'],
          ),
          before: const ScoreMetadata(
            lyricists: ['Aloys Jeitteles'],
            languages: ['de'],
            genres: ['Lied'],
          ),
        );

        expect(sent['copyright'], copyright);
        expect(sent['languages'], ['nl', 'de']);
        expect(sent['genres'], ['Mélodie', 'Romantic']);
        final before = sent['before']! as Map<String, Object?>;
        expect(before['languages'], ['de']);
        expect(before['genres'], ['Lied']);
        expect(
          (before['creators']! as Map<String, Object?>)['lyricists'],
          ['Aloys Jeitteles'],
          reason: 'what the correction started from is sent along',
        );
      });
    }
  });
}
