import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/links/models.dart';
import 'package:score/router.dart';

final _router = AppRouter();

List<String> _pathsAt(String address) => [
  for (final route in _router.stackAt(address)) _router.pathOf(route),
];

PageRouteInfo _at(String address) => _router.stackAt(address).last;

Matcher _route(
  String name, {
  Map<String, Object?> path = const {},
  Map<String, Object?> query = const {},
}) => isA<PageRouteInfo>()
    .having((r) => r.routeName, 'routeName', name)
    .having((r) => r.rawPathParams, 'path', path)
    .having((r) => r.rawQueryParams, 'query', query);

void main() {
  group('reading an address', () {
    test('a song of a set carries the set, and which of its songs', () {
      expect(
        _at('/sets/def/ghi'),
        _route(SetEntryRoute.name, path: {'setId': 'def', 'entryId': 'ghi'}),
      );
    });

    test('a piece of a collection carries the collection, and which piece', () {
      expect(
        _at('/collections/def/ghi'),
        _route(
          CollectionEntryRoute.name,
          path: {'collectionId': 'def', 'entryId': 'ghi'},
        ),
      );
    });

    test('a link to a score carries the link', () {
      expect(
        _at('/links/abc'),
        _route(LinkedScoreRoute.name, path: {'linkId': 'abc'}),
      );
    });

    test('anything unrecognised is the list of scores', () {
      expect(_at('/nowhere'), _route(ScoresRoute.name));
      expect(_at('/'), _route(ScoresRoute.name));
      expect(_at('/scores'), _route(ScoresRoute.name));
    });

    test('an address that cannot be read at all is the list of scores', () {
      expect(_at('/scores/%E9t%E9'), _route(ScoresRoute.name));
      expect(_at('/sets/abc?isPerforming=%FF'), _route(ScoresRoute.name));
      expect(_router.stackAt('//a:b/'), [_route(ScoresRoute.name)]);
    });

    test('a trailing slash is the same page', () {
      expect(_at('/sets/'), _route(SetsRoute.name));
      expect(_at('/collections/'), _route(CollectionsRoute.name));
    });

    test(
      'the addresses of the app this replaced still lead where they did',
      () {
        expect(
          _at('/scores/detail.html?id=abc'),
          _route(ScoreDetailRoute.name, path: {'scoreId': 'abc'}),
        );
        expect(_at('/scores/detail.html'), _route(NewScoreRoute.name));
        expect(
          _at('/scores/abc?set=def&entry=ghi'),
          _route(SetEntryRoute.name, path: {'setId': 'def', 'entryId': 'ghi'}),
        );
        expect(
          _at('/scores/abc?collection=def&entry=ghi'),
          _route(
            CollectionEntryRoute.name,
            path: {'collectionId': 'def', 'entryId': 'ghi'},
          ),
        );
        expect(
          _at('/scores/perform.html?id=abc&set=def&entry=ghi'),
          _route(
            SetEntryRoute.name,
            path: {'setId': 'def', 'entryId': 'ghi'},
            query: {'isPerforming': 'true'},
          ),
        );
        expect(
          _at('/scores/perform.html?id=abc'),
          _route(
            ScoreDetailRoute.name,
            path: {'scoreId': 'abc'},
            query: {'isPerforming': 'true'},
          ),
        );
        expect(
          _at('/sets/detail.html?id=def'),
          _route(SetDetailRoute.name, path: {'setId': 'def'}),
        );
        expect(
          _at('/collections/detail.html?id=def'),
          _route(CollectionDetailRoute.name, path: {'collectionId': 'def'}),
        );
        expect(
          _at('/scores/abc/perform'),
          _route(
            ScoreDetailRoute.name,
            path: {'scoreId': 'abc'},
            query: {'isPerforming': 'true'},
          ),
        );
        expect(
          _at('/scores/abc/perform?set=def&entry=ghi'),
          _route(
            SetEntryRoute.name,
            path: {'setId': 'def', 'entryId': 'ghi'},
            query: {'isPerforming': 'true'},
          ),
        );
        expect(
          _at('/scores/abc/perform?collection=def&entry=ghi'),
          _route(
            CollectionEntryRoute.name,
            path: {'collectionId': 'def', 'entryId': 'ghi'},
            query: {'isPerforming': 'true'},
          ),
        );
        expect(_at('/profile.html'), _route(ProfileRoute.name));
        expect(_at('/settings.html'), _route(SettingsRoute.name));
      },
    );

    test('a score of a set opened from an old link goes back through it', () {
      expect(_pathsAt('/scores/abc?set=def&entry=ghi'), [
        '/scores',
        '/sets',
        '/sets/def',
        '/sets/def/ghi',
      ]);
    });

    test('a new score is not a score called new', () {
      expect(_at('/scores/new'), _route(NewScoreRoute.name));
    });

    test('uploading a collection is not a collection called upload', () {
      expect(_at('/collections/upload'), _route(UploadCollectionRoute.name));
    });

    test('a score is played from its own address', () {
      expect(
        _at('/scores/abc?isPerforming=true'),
        _route(
          ScoreDetailRoute.name,
          path: {'scoreId': 'abc'},
          query: {'isPerforming': 'true'},
        ),
      );
      expect(
        _at('/scores/abc'),
        _route(ScoreDetailRoute.name, path: {'scoreId': 'abc'}),
      );
    });

    test('an address read and written again is the address it was', () {
      const addresses = [
        '/scores',
        '/scores/new',
        '/scores/abc',
        '/scores/abc?isPerforming=true',
        '/sets',
        '/sets/abc',
        '/sets/abc/def',
        '/sets/abc/def?isPerforming=true',
        '/collections',
        '/collections/upload',
        '/collections/abc',
        '/collections/abc/def',
        '/collections/abc/def?isPerforming=true',
        '/links/abc',
        '/links/abc?isPerforming=true',
        '/profile',
        '/settings',
        '/settings/logs',
      ];

      for (final address in addresses) {
        expect(_router.pathOf(_at(address)), address);
      }
    });

    test('a page that is not played says nothing about playing', () {
      expect(
        _router.pathOf(SetEntryRoute(setId: 'abc', entryId: 'def')),
        '/sets/abc/def',
      );
    });
  });

  group('what a link opens onto', () {
    test('a score has the list of scores behind it, once', () {
      expect(_pathsAt('/scores/abc'), ['/scores', '/scores/abc']);
    });

    test('a score played on its own has only the list of scores behind it', () {
      expect(_pathsAt('/scores/abc?isPerforming=true'), [
        '/scores',
        '/scores/abc?isPerforming=true',
      ]);
    });

    // Whoever is handed a link is handed one score. The library is not
    // theirs, so there is no list of it to go back to.
    test('a link to a score has nothing behind it', () {
      expect(_pathsAt('/links/abc'), ['/links/abc']);
      expect(_pathsAt('/links/abc?isPerforming=true'), [
        '/links/abc?isPerforming=true',
      ]);
    });

    test('the address a link is handed out as is the page that opens it', () {
      final address = Link(
        id: 'abc',
        expiresAt: DateTime.utc(2026),
      ).addressIn(Uri.parse('https://score.test/'));

      expect(
        _at(address.path),
        _route(LinkedScoreRoute.name, path: {'linkId': 'abc'}),
      );
    });

    test('a set has the list of sets behind it', () {
      expect(_pathsAt('/sets/def'), ['/scores', '/sets', '/sets/def']);
    });

    test('a song of a set is left through that set', () {
      expect(_pathsAt('/sets/def/ghi?isPerforming=true'), [
        '/scores',
        '/sets',
        '/sets/def',
        '/sets/def/ghi?isPerforming=true',
      ]);
    });

    test('uploading a collection is left to the list of collections', () {
      expect(_pathsAt('/collections/upload'), [
        '/scores',
        '/collections',
        '/collections/upload',
      ]);
    });

    test('a piece of a collection is left through it', () {
      expect(_pathsAt('/collections/def/ghi'), [
        '/scores',
        '/collections',
        '/collections/def',
        '/collections/def/ghi',
      ]);
    });

    test('the list of scores is not put behind itself', () {
      expect(_pathsAt('/'), ['/scores']);
      expect(_pathsAt('/nowhere'), ['/scores']);
    });

    test('every address leads somewhere, and ends where it was pointed', () {
      const addresses = [
        '/scores',
        '/scores/abc',
        '/scores/abc?isPerforming=true',
        '/sets',
        '/sets/abc',
        '/sets/abc/def',
        '/sets/abc/def?isPerforming=true',
        '/collections',
        '/collections/abc',
        '/collections/abc/def',
        '/collections/abc/def?isPerforming=true',
        '/profile',
        '/settings',
      ];

      for (final address in addresses) {
        final stack = _pathsAt(address);
        expect(stack, isNotEmpty, reason: address);
        expect(stack.last, address, reason: address);
        expect(stack.toSet().length, stack.length, reason: address);
      }
    });
  });
}
