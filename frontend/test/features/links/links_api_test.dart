import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/config.dart';
import 'package:score/features/auth/authentication_exception.dart';
import 'package:score/features/links/storage/links_api.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';

const _linkId = 'c0c0c0c0-0000-4000-8000-000000000001';
const _scoreId = 'b0b0b0b0-0000-4000-8000-000000000001';
const _musicXml = 'application/vnd.recordare.musicxml';

LinksApi _apiAnswering(
  http.Response Function(http.Request) answer, {
  Future<String> Function()? authToken,
}) => LinksApi(
  clientFactory: ApiClientFactory(
    config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
    inner: MockClient((request) async => answer(request)),
    authToken: authToken ?? () async => 'a-token',
  ),
);

/// Nobody is signed in, the way whoever is handed a link is not: asking for a
/// token is refused before a request could be sent with one.
Future<String> _nobodySignedIn() async => throw const SignInRequired();

http.Response _json(Object body, int status, {String? contentType}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': contentType ?? 'application/json'},
    );

http.Response _problem(String errorCode, int status) => _json(
  {
    'type': 'about:blank',
    'title': 'Not Found',
    'status': status,
    'detail': 'no link found with the given id; it may have run out',
    'instance': 'urn:uuid:00000000-0000-0000-0000-000000000000',
    'errorCode': errorCode,
  },
  status,
  contentType: 'application/problem+json',
);

const Map<String, Object?> _link = {
  'id': _linkId,
  'expires_at': '2026-12-28T21:14:00Z',
  'score': {
    'id': _scoreId,
    'work': {'title': 'Après un rêve', 'number': 'Op. 7'},
    'movement': {'title': '', 'number': ''},
    'creators': {
      'composers': ['Gabriel Fauré'],
      'lyricists': <String>[],
    },
    'languages': <String>[],
    'instruments': <String>[],
    'last_changed_at': '2026-02-01T00:00:00Z',
    'tags': <String>[],
    'copyright': '',
  },
};

void main() {
  group('making a link', () {
    test('is asked of the score, as whoever is signed in, saying how long '
        'it is to work', () async {
      late http.Request sent;
      final api = _apiAnswering((request) {
        sent = request;
        return _json(_link, 201);
      });

      final link = await api.createLink(_scoreId, days: 7);

      expect(sent.method, 'POST');
      expect(sent.url.path, '/scores/$_scoreId/links');
      expect(sent.headers['Authorization'], 'Bearer a-token');
      expect(jsonDecode(sent.body), {'expires_in_days': 7});
      expect(link.id, _linkId);
      expect(link.expiresAt, DateTime.utc(2026, 12, 28, 21, 14));
    });

    test('to a score that is gone says so', () async {
      final api = _apiAnswering((_) => _problem('score_not_found', 404));

      await expectLater(
        api.createLink(_scoreId, days: 7),
        throwsA(
          isA<ApiException>().having(
            (refusal) => refusal.errorCode,
            'errorCode',
            ErrorCode.scoreNotFound,
          ),
        ),
      );
    });
  });

  group('opening a link', () {
    test('asks nobody who they are', () async {
      final sent = <http.Request>[];
      final api = _apiAnswering(
        (request) {
          sent.add(request);
          // The way the server chooses: the document only when it is asked for
          // and nothing else is.
          return request.headers['accept'] != _musicXml
              ? _json(_link, 200)
              : http.Response.bytes(
                  utf8.encode('<score-partwise/>'),
                  200,
                  headers: {'content-type': _musicXml},
                );
        },
        authToken: _nobodySignedIn,
      );

      final linked = await api.getLink(_linkId);
      final document = await api.getLinkMusicXml(_linkId);

      expect(sent, hasLength(2));
      for (final request in sent) {
        expect(request.method, 'GET');
        expect(request.url.path, '/links/$_linkId');
        expect(
          request.headers.keys.map((name) => name.toLowerCase()),
          isNot(contains('authorization')),
        );
      }
      expect(sent.last.headers['accept'], _musicXml);
      expect(linked?.link.id, _linkId);
      expect(linked?.link.expiresAt, DateTime.utc(2026, 12, 28, 21, 14));
      expect(linked?.score.id, _scoreId);
      expect(linked?.score.title, 'Après un rêve');
      expect(linked?.score.creators.composers, ['Gabriel Fauré']);
      expect(document, '<score-partwise/>');
    });

    test('that has run out, or never was, opens nothing', () async {
      final api = _apiAnswering(
        (_) => _problem('link_not_found', 404),
        authToken: _nobodySignedIn,
      );

      expect(await api.getLink(_linkId), isNull);
      expect(await api.getLinkMusicXml(_linkId), isNull);
    });

    test('that lost a piece of its address opens nothing', () async {
      final api = _apiAnswering(
        (_) => _problem('invalid_request', 400),
        authToken: _nobodySignedIn,
      );

      expect(await api.getLink('c0c0c0c0-0000-4000'), isNull);
    });

    test('says so when the server fails rather than that it opens '
        'nothing', () async {
      final api = _apiAnswering(
        (_) => _problem('internal_error', 500),
        authToken: _nobodySignedIn,
      );

      await expectLater(api.getLink(_linkId), throwsA(isA<ApiException>()));
      await expectLater(
        api.getLinkMusicXml(_linkId),
        throwsA(isA<ApiException>()),
      );
    });

    test('says the server cannot be reached when it cannot', () async {
      final api = _apiAnswering(
        (_) => throw http.ClientException('no route to host'),
        authToken: _nobodySignedIn,
      );

      await expectLater(
        api.getLink(_linkId),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'status', isNull),
        ),
      );
      await expectLater(
        api.getLinkMusicXml(_linkId),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'status', isNull),
        ),
      );
    });
  });
}
