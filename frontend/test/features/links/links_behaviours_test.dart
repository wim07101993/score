import 'dart:io';

import 'package:behaviour/behaviour.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:score/behaviours/exception_or.dart';
import 'package:score/features/links/behaviours/create_link.dart';
import 'package:score/features/links/behaviours/open_link.dart';
import 'package:score/features/links/models.dart';
import 'package:score/features/links/storage/links_api.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/storage/server_unreachable_exception.dart';

import '../../test_api.dart';

class _Api() extends LinksApi {
  this : super(clientFactory: testClientFactory());

  bool reachable = true;

  /// The links that still work, by id, with the document of the score each
  /// opens.
  final Map<String, ({Link link, Score score, String? document})> links = {};

  final List<({String scoreId, int days})> made = [];

  @override
  Future<bool> canBeReached() async => reachable;

  @override
  Future<Link> createLink(String scoreId, {required int days}) async {
    made.add((scoreId: scoreId, days: days));
    return Link(
      id: 'made-${made.length}',
      expiresAt: DateTime.utc(2026, 12, 21).add(Duration(days: days)),
    );
  }

  @override
  Future<({Link link, Score score})?> getLink(String linkId) async {
    final linked = links[linkId];
    return linked == null ? null : (link: linked.link, score: linked.score);
  }

  @override
  Future<String?> getLinkMusicXml(String linkId) async =>
      links[linkId]?.document;
}

final _expiresAt = DateTime.utc(2026, 12, 28);

({Link link, Score score, String? document}) _linked({String? document}) => (
  link: Link(id: 'handed-over', expiresAt: _expiresAt),
  score: Score(
    id: 'beethoven',
    lastChangedAt: DateTime.utc(2026),
    work: const Work(title: 'Sample'),
  ),
  document: document,
);

void main() {
  late _Api api;

  setUp(() => api = _Api());

  group('making a link', () {
    test('asks the server for one that works as long as was chosen', () async {
      final link = (await CreateLink(api: api)(
        const CreateLinkParams(
          scoreId: 'beethoven',
          lifetime: LinkLifetime.week,
        ),
      )).orThrow();

      expect(api.made, [(scoreId: 'beethoven', days: 7)]);
      expect(link.id, 'made-1');
    });

    test('takes the server', () async {
      api.reachable = false;

      final result = await CreateLink(api: api)(
        const CreateLinkParams(
          scoreId: 'beethoven',
          lifetime: LinkLifetime.day,
        ),
      );

      expect(
        result,
        isA<Failed<Link>>().having(
          (failed) => failed.reason,
          'reason',
          isA<ServerUnreachableException>(),
        ),
      );
      expect(api.made, isEmpty);
    });

    test('offers nothing the server would refuse', () {
      for (final lifetime in LinkLifetime.values) {
        expect(lifetime.days, inInclusiveRange(1, 30));
      }
    });
  });

  group('opening a link', () {
    test('reads the score it opens, and until when', () async {
      api.links['handed-over'] = _linked(
        document: File(
          '../test/example_data/BeetAnGeSample.musicxml',
        ).readAsStringSync(),
      );

      final opened = (await OpenLink(api: api)('handed-over')).orThrow();

      expect(opened?.link.expiresAt, _expiresAt);
      expect(opened?.score.metadata.title, 'Sample');
      expect(opened?.score.score.parts, isNotEmpty);
    });

    test('that opens nothing answers nothing', () async {
      expect((await OpenLink(api: api)('never-given')).orThrow(), isNull);
    });

    test('that runs out between the score and its document answers '
        'nothing', () async {
      api.links['handed-over'] = _linked();

      expect((await OpenLink(api: api)('handed-over')).orThrow(), isNull);
    });

    test('takes the server: nothing of it is kept here', () async {
      api
        ..reachable = false
        ..links['handed-over'] = _linked(document: '<score-partwise/>');

      final result = await OpenLink(api: api)('handed-over');

      expect(
        result,
        isA<Failed<OpenedLink?>>().having(
          (failed) => failed.reason,
          'reason',
          isA<ServerUnreachableException>(),
        ),
      );
    });
  });

  group('the address of a link', () {
    final link = Link(id: 'abc', expiresAt: _expiresAt);

    test('is a page of the web app', () {
      expect(
        link.addressIn(Uri.parse('https://score.test/')),
        Uri.parse('https://score.test/links/abc'),
      );
    });

    test('is under the path the web app is served under', () {
      expect(
        link.addressIn(Uri.parse('https://someone.github.io/score/')),
        Uri.parse('https://someone.github.io/score/links/abc'),
      );
    });
  });
}
