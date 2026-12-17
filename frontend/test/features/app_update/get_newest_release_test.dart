import 'dart:convert';

import 'package:behaviour/behaviour.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/features/app_update/behaviours/get_newest_release.dart';

void main() {
  test('answers the version of the newest release, without the v', () async {
    late http.Request asked;
    final getNewestRelease = GetNewestRelease(
      monitor: null,
      httpClient: MockClient((request) async {
        asked = request;
        return http.Response(jsonEncode({'tag_name': 'v0.11.0'}), 200);
      }),
    );

    final result = await getNewestRelease();

    expect(asked.url, GetNewestRelease.latestRelease);
    expect(result, isA<Success<String>>());
    expect((result as Success<String>).value, '0.11.0');
  });

  test('fails when GitHub does not answer with a release', () async {
    final getNewestRelease = GetNewestRelease(
      monitor: null,
      httpClient: MockClient((_) async => http.Response('Not Found', 404)),
    );

    expect(await getNewestRelease(), isA<Failed<String>>());
  });
}
