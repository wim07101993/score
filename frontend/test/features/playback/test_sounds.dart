import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score/config.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/storage/sounds_api.dart';
import 'package:score/storage/clients.dart';

const testCredit = {
  'title': 'Test recordings',
  'makers': ['Somebody', 'Somebody else'],
  'source': 'https://example.com',
  'licence': 'CC0-1.0',
  'licenceText': 'Free to use.',
  'changes': 'Cut.',
};

Uint8List soundFile({String recordings = 'recordings'}) {
  final header = utf8.encode(
    jsonEncode({
      'format': 1,
      'credits': [testCredit],
    }),
  );
  final length = ByteData(4)..setUint32(0, header.length, Endian.little);
  return Uint8List.fromList([
    ...utf8.encode('SNDS'),
    ...length.buffer.asUint8List(),
    ...header,
    ...utf8.encode(recordings),
  ]);
}

Sound soundOf(String name, Uint8List file, {String digest = 'one'}) =>
    Sound(name: name, digest: digest, size: file.length, format: 1);

/// A server with instruments, which can be made to fail.
class TestSoundsServer() {
  final Map<String, (String digest, Uint8List file)> files = {};
  final List<String> asked = [];

  /// What to answer instead of an instrument, for as often as it is in here.
  final Map<String, List<http.Response>> insteadOf = {};
  bool isReachable = true;

  /// What an answer waits for, where a test has to be there halfway.
  Future<void>? hold;
  int format = 1;

  void put(String name, {String digest = 'one', String recordings = 'x'}) =>
      files[name] = (digest, soundFile(recordings: recordings));

  late final api = SoundsApi(
    clientFactory: ApiClientFactory(
      config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
      inner: MockClient(_answer),
      authToken: () async => 'a-token',
    ),
  );

  Future<http.Response> _answer(http.Request request) async {
    if (!isReachable) {
      throw http.ClientException('no network');
    }
    if (request.url.path == '/sounds') {
      return http.Response(
        jsonEncode([
          for (final MapEntry(key: name, value: (digest, file))
              in files.entries)
            {
              'name': name,
              'digest': digest,
              'size': file.length,
              'format': format,
              'credits': [
                {
                  for (final MapEntry(:key, :value) in testCredit.entries)
                    key == 'licenceText' ? 'licence_text' : key: value,
                },
              ],
            },
        ]),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    final name = request.url.pathSegments.last;
    asked.add(name);
    await hold;
    if (insteadOf[name] case final answers? when answers.isNotEmpty) {
      return answers.removeAt(0);
    }
    final (digest, file) = files[name]!;
    return http.Response.bytes(
      file,
      200,
      headers: {
        'content-type': 'application/octet-stream',
        'etag': '"$digest"',
      },
    );
  }
}

http.Response problem(int status, String errorCode) => http.Response(
  jsonEncode({
    'type': 'about:blank',
    'title': '',
    'status': status,
    'detail': '',
    'instance': 'urn:uuid:00000000-0000-0000-0000-000000000000',
    'errorCode': errorCode,
  }),
  status,
  headers: {'content-type': 'application/problem+json'},
);
