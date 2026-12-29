import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/config.dart';
import 'package:score/features/auth/authentication_exception.dart';
import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';
import 'package:songbird_score/songbird_score.dart' show Fraction;

void main() {
  SetsApi answering(int status, Object body, {String? contentType}) => SetsApi(
    clientFactory: ApiClientFactory(
      config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
      inner: MockClient(
        (_) async => http.Response(
          body is String ? body : jsonEncode(body),
          status,
          headers: {
            'content-type':
                contentType ??
                (status < 300
                    ? 'application/json'
                    : 'application/problem+json'),
          },
        ),
      ),
      authToken: () async => 'a-token',
    ),
  );

  Matcher failure({required int? status}) => throwsA(
    isA<ApiException>().having((error) => error.statusCode, 'status', status),
  );

  test('a set that is there is read', () async {
    final api = answering(200, _set);

    expect((await api.getSet('the-set'))?.title, 'Zomerbar');
  });

  test('a song with no score is read as having none', () async {
    final api = answering(200, {
      ..._set,
      'entries': [
        {
          'id': 'paper',
          'position': 0,
          'score_id': null,
          'score_digest': null,
          'has_newer_score': false,
          'description': 'Blue Bossa',
          'transposition': 0,
          'view': {'transposition': 0, 'hidden_parts': <String>[], 'zoom': 1},
          'annotations': {'strokes': <Object>[]},
        },
      ],
    });

    final entry = (await api.getSet('the-set'))!.entries.single;
    expect(entry.scoreId, isNull);
  });

  test('what is drawn on a song is sent and read back the same', () async {
    late http.Request sent;
    final api = SetsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((request) async {
          sent = request;
          // The server writes a whole number without a fraction.
          return http.Response(
            request.body.replaceAll('.0', ''),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        authToken: () async => 'a-token',
      ),
    );
    final stroke = Stroke(
      partId: 'P1',
      staff: 2,
      measure: 12,
      position: Fraction(3, 8),
      color: const Color(0xFF0A2F2F),
      points: const [Offset(0, -1), Offset(0.75, 2)],
    );

    final saved = await api.putEntryAnnotations(
      '00000000-0000-0000-0000-0000000000a1',
      '00000000-0000-0000-0000-0000000000b1',
      [stroke],
    );

    expect(sent.method, 'PUT');
    expect(sent.url.path, endsWith('/annotations'));
    expect(saved, [stroke]);
  });

  test('the music of a song is read as it was sent', () async {
    const music = '<score-partwise><!-- Één --></score-partwise>';
    late http.Request sent;
    final api = SetsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((request) async {
          sent = request;
          return http.Response.bytes(
            utf8.encode(music),
            200,
            headers: {'content-type': 'application/vnd.recordare.musicxml'},
          );
        }),
        authToken: () async => 'a-token',
      ),
    );

    expect(await api.getEntryScore('the-set', 'the-entry'), music);
    expect(sent.url.path, '/sets/the-set/entries/the-entry/score');
  });

  test('a set the API says is not there is nothing', () async {
    final api = answering(404, _problem('set_not_found', 404));

    expect(await api.getSet('the-set'), isNull);
  });

  test("a 404 that is not the API's is a failure by its status", () async {
    final api = answering(
      404,
      '<html>Not Found</html>',
      contentType: 'text/html',
    );

    await expectLater(
      api.getSet('the-set'),
      failure(status: 404),
    );
  });

  test('a server without the endpoint has not refused anything', () async {
    final api = answering(404, _problem('endpoint_not_found', 404));

    await expectLater(
      api.deleteSet('the-set'),
      failure(status: 404),
    );
  });

  SetsApi talkingTo(Future<http.Response> Function(http.Request) answer) =>
      SetsApi(
        clientFactory: ApiClientFactory(
          config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
          inner: MockClient(answer),
          authToken: () async => 'a-token',
        ),
      );

  test(
    'a set deleted with its scores asks for them, and is told which went and '
    'which stayed',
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

      final scores = await api.deleteSetWithItsScores(
        '00000000-0000-0000-0000-0000000000a1',
      );

      expect(sent.method, 'DELETE');
      expect(sent.url.queryParameters['With-Scores'], 'true');
      expect(scores.deleted, ['00000000-0000-0000-0000-000000000001']);
      expect(scores.kept, ['00000000-0000-0000-0000-000000000002']);
    },
  );

  test('a set deleted on its own does not ask for its scores', () async {
    late http.Request sent;
    final api = talkingTo((request) async {
      sent = request;
      return http.Response('', 204);
    });

    await api.deleteSet('00000000-0000-0000-0000-0000000000a1');

    expect(sent.method, 'DELETE');
    expect(sent.url.queryParameters['With-Scores'], isNot('true'));
  });

  test('deleting a set that is gone already is done', () async {
    final api = answering(404, _problem('set_not_found', 404));

    await api.deleteSet('the-set');
  });

  test("somebody else's set is refused for good", () async {
    final api = answering(403, _problem('not_set_owner', 403));

    await expectLater(
      api.putSet('the-set', {
        'title': 'Zomerbar',
        'description': '',
        'shared_with': <String>[],
      }),
      failure(status: 403),
    );
  });

  test('a failure in words this app does not know keeps its status', () async {
    final api = answering(409, _problem('a_code_from_the_future', 409));

    await expectLater(
      api.getSet('the-set'),
      failure(status: 409),
    );
  });

  test('every request is signed with the token of the moment', () async {
    final sent = <String?>[];
    var token = 'first';
    final api = SetsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((request) async {
          sent.add(request.headers['Authorization']);
          return http.Response(
            '[]',
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        authToken: () async => token,
      ),
    );

    await api.listChanges(since: DateTime.utc(1970));
    token = 'second';
    await api.listChanges(since: DateTime.utc(1970));

    expect(sent, ['Bearer first', 'Bearer second']);
  });

  test('nobody signed in is not the network failing', () async {
    final api = SetsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((_) => fail('nothing is sent')),
        authToken: () async => throw const SignInRequired(),
      ),
    );

    await expectLater(
      api.listChanges(since: DateTime.utc(1970)),
      throwsA(isA<SignInRequired>()),
    );
  });

  test('a set deleted there is listed as only its id', () async {
    final api = answering(200, [
      _set,
      {'id': 'gone', 'deleted_at': '2026-09-01T00:00:00Z'},
    ]);

    final changes = await api.listChanges(since: DateTime.utc(1970));

    expect(changes.changed.single.id, 'the-set');
    expect(changes.deleted.single.id, 'gone');
    expect(changes.deleted.single.deletedAt, DateTime.utc(2026, 9));
  });

  test('nothing answering is a failure with no status', () async {
    final api = SetsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((_) => throw http.ClientException('offline')),
        authToken: () async => 'a-token',
      ),
    );

    await expectLater(
      api.listChanges(since: DateTime.utc(1970)),
      failure(status: null),
    );
  });

  test('a set says whether it has a poster, and nothing more', () async {
    expect(
      (await answering(200, {..._set, 'has_poster': true}).getSet('the-set'))!
          .hasPoster,
      isTrue,
    );
    expect((await answering(200, _set).getSet('the-set'))!.hasPoster, isFalse);
  });

  test('a poster comes back as the picture it is, with its tag', () async {
    final picture = [0x89, 0x50, 0x4E, 0x47, 1, 2, 3];
    final asked = <http.BaseRequest>[];
    final api = SetsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((request) async {
          asked.add(request);
          return http.Response.bytes(
            picture,
            200,
            headers: {'content-type': 'image/png', 'etag': '"abc"'},
          );
        }),
        authToken: () async => 'a-token',
      ),
    );

    final fetched = await api.getPoster('the-set');

    expect(
      fetched,
      isA<PosterPicture>()
          .having((poster) => poster.picture, 'picture', picture)
          .having((poster) => poster.etag, 'etag', '"abc"'),
    );
    expect(
      asked.single.headers.keys.map((name) => name.toLowerCase()),
      isNot(contains('if-none-match')),
      reason: 'a device that kept nothing has nothing to ask with',
    );
  });

  test('a poster that is still the one kept is not sent again', () async {
    final asked = <http.BaseRequest>[];
    final api = SetsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient((request) async {
          asked.add(request);
          return http.Response('', 304, headers: {'etag': '"abc"'});
        }),
        authToken: () async => 'a-token',
      ),
    );

    final fetched = await api.getPoster('the-set', ifNoneMatch: '"abc"');

    expect(
      fetched,
      isA<PosterNotModified>().having((poster) => poster.etag, 'etag', '"abc"'),
    );
    expect(asked.single.headers['If-None-Match'], '"abc"');
  });

  test('a set without a poster has no picture to fetch', () async {
    final api = answering(404, _problem('set_poster_not_found', 404));

    expect(await api.getPoster('the-set'), isNull);
  });

  test('a poster that is put up answers the tag it is known by', () async {
    final api = SetsApi(
      clientFactory: ApiClientFactory(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        inner: MockClient(
          (_) async => http.Response('', 204, headers: {'etag': '"abc"'}),
        ),
        authToken: () async => 'a-token',
      ),
    );

    expect(await api.putPoster('the-set', 'image/png', Uint8List(1)), '"abc"');
  });

  test(
    'a poster the server will not take is a failure by its status',
    () async {
      final api = answering(413, _problem('request_body_too_large', 413));

      await expectLater(
        api.putPoster('the-set', 'image/png', Uint8List(1)),
        failure(status: 413),
      );
    },
  );
}

final _set = {
  'id': 'the-set',
  'title': 'Zomerbar',
  'description': '',
  'entries': <Object>[],
  'is_owner': true,
  'shared_with': <String>[],
  'has_poster': false,
  'is_favourite': false,
  'last_changed_at': '2026-02-01T00:00:00Z',
};

Map<String, Object?> _problem(String errorCode, int status) => {
  'type': 'about:blank',
  'title': '',
  'status': status,
  'detail': errorCode.replaceAll('_', ' '),
  'instance': 'urn:uuid:00000000-0000-0000-0000-000000000000',
  'errorCode': errorCode,
};
