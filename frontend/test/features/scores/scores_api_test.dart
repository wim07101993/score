import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/config.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/storage/clients.dart';

void main() {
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
}
