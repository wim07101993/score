import 'dart:async';
import 'dart:convert';

import 'package:behaviour/behaviour.dart';
import 'package:http/http.dart' as http;

/// The version of the newest release of the app on GitHub, as its tag names
/// it without the `v`: `0.11.0`.
class GetNewestRelease({
  required super.monitor,
  required final http.Client httpClient,
}) extends BehaviourWithoutInput<String> {
  // Where the releases are made (.github/workflows/release.yml). A server
  // that runs an older one still gets told about the newer one; that is the
  // point of asking.
  static final Uri latestRelease = Uri.parse(
    'https://api.github.com/repos/wim07101993/score/releases/latest',
  );

  @override
  String get description => 'asking GitHub for the newest release';

  @override
  Future<String> action(BehaviourTrack? track) async {
    final response = await httpClient
        .get(
          latestRelease,
          headers: const {'Accept': 'application/vnd.github+json'},
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw http.ClientException(
        'GitHub answered ${response.statusCode}',
        latestRelease,
      );
    }
    final release = jsonDecode(response.body) as Map<String, dynamic>;
    final tag = release['tag_name'] as String;
    return tag.startsWith('v') ? tag.substring(1) : tag;
  }
}
