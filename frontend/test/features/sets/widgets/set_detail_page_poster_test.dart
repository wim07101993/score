import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sets/widgets/set_poster_image.dart';
import 'package:score/router.dart';

import '../../../test_get_it.dart';

const _viewer = {
  'sub': 'player',
  'roles': {'score_viewer': <String, dynamic>{}},
};

ScoreSet _set({required bool isOwner, SetPoster? poster}) => ScoreSet(
  id: 'friday',
  title: 'Friday',
  description: 'Two sets of 45',
  entries: const [
    SetEntry(
      id: 'birthday',
      scoreId: null,
      description: 'Happy birthday',
      transposition: 0,
    ),
  ],
  sharedWith: const [],
  isOwner: isOwner,
  poster: poster,
  lastChangedAt: DateTime.utc(2026),
);

const _poster = SetPoster(
  mediaType: 'image/png',
  width: 1240,
  height: 1754,
  digest: 'kept',
);

Future<void> _open(WidgetTester tester, Size size, ScoreSet set) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(user: _viewer);
    await GetIt.I<SetsDatabase>().put(set);
  });
  final router = AppRouter();
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router.config(
        deepLinkBuilder: (_) => DeepLink([SetDetailRoute(setId: set.id)]),
      ),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
  await tester.pump();
}

void main() {
  tearDown(() => GetIt.I.popScope());

  for (final (screen, size, beside) in [
    ('a phone', const Size(400, 800), false),
    ('a tablet on its side', const Size(1200, 800), true),
  ]) {
    testWidgets('the poster of a set is shown on $screen', (tester) async {
      await _open(tester, size, _set(isOwner: false, poster: _poster));

      final poster = find.byType(SetPosterImage);
      expect(poster, findsOneWidget);
      final running = tester.getTopLeft(find.text('Played in this order'));
      final at = tester.getRect(poster);
      if (beside) {
        expect(at.right, lessThan(running.dx), reason: 'beside the songs');
      } else {
        expect(at.bottom, lessThan(running.dy), reason: 'above the songs');
      }
      expect(at.height, greaterThan(at.width), reason: 'a poster is upright');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a set without a poster shows none', (tester) async {
    await _open(tester, const Size(400, 800), _set(isOwner: false));

    expect(find.byType(SetPosterImage), findsNothing);
    expect(find.text('Played in this order'), findsOneWidget);
  });

  testWidgets('the owner puts up a poster while changing the set', (
    tester,
  ) async {
    await _open(tester, const Size(400, 800), _set(isOwner: true));

    await tester.tap(find.byTooltip('Change the set'));
    await tester.pumpAndSettle();

    expect(find.text('Put up a poster'), findsOneWidget);
    expect(find.text('Take it down'), findsNothing);
  });

  testWidgets('a poster that is up can be replaced or taken down', (
    tester,
  ) async {
    await _open(
      tester,
      const Size(400, 800),
      _set(isOwner: true, poster: _poster),
    );

    await tester.tap(find.byTooltip('Change the set'));
    await tester.pumpAndSettle();

    expect(find.text('Replace the poster'), findsOneWidget);
    expect(find.text('Take it down'), findsOneWidget);
  });
}
