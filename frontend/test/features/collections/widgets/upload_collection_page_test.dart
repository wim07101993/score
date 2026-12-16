import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/router.dart';

import '../../../test_get_it.dart';
import '../../../test_uploads.dart';

const _editor = {
  'sub': 'librarian',
  'roles': {
    'score_editor': <String, dynamic>{},
    'score_viewer': <String, dynamic>{},
  },
};

Future<AppRouter> _open(WidgetTester tester, PageRouteInfo route) async {
  final router = AppRouter();
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router.config(
        deepLinkBuilder: (_) => DeepLink(AppRouter.stackFor(route)),
      ),
    ),
  );
  await tester.pump();
  return router;
}

/// Lets the uploads, and the in-memory stores they write to, run to the end.
Future<void> _upload(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets('is offered to an editor, next to making one by hand', (
    tester,
  ) async {
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      files: const [],
      scores: TestScoresApi(),
      collections: TestCollectionsApi(),
    );
    await _open(tester, const CollectionsRoute());
    await _upload(tester);

    expect(find.text('Upload a collection'), findsOneWidget);
    expect(find.text('New collection'), findsOneWidget);
  });

  testWidgets('is not offered to a player who cannot upload scores', (
    tester,
  ) async {
    await tester.runAsync(
      () => GetIt.I.registerForTesting(
        user: const {
          'sub': 'player',
          'roles': {'score_viewer': <String, dynamic>{}},
        },
      ),
    );
    GetIt.I.uploadForTesting(
      files: const [],
      scores: TestScoresApi(),
      collections: TestCollectionsApi(),
    );
    await _open(tester, const CollectionsRoute());
    await _upload(tester);

    expect(find.text('Upload a collection'), findsNothing);
    expect(find.text('New collection'), findsOneWidget);
  });

  testWidgets(
    'holds the files that were uploaded, and those sent again once they are',
    (tester) async {
      final scores = TestScoresApi()..refused.add('Blue Bossa');
      final collections = TestCollectionsApi();
      await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
      GetIt.I.uploadForTesting(
        scores: scores,
        collections: collections,
        files: [
          scoreFile('Real Book - 001 Autumn Leaves.musicxml', title: 'Autumn'),
          scoreFile('Real Book - 002 Blue Bossa.musicxml', title: 'Blue Bossa'),
          notAScoreFile('Real Book - 000 Cover.xml'),
        ],
      );
      final router = await _open(tester, const UploadCollectionRoute());

      await tester.tap(find.text('Choose the scores'));
      await tester.pumpAndSettle();
      expect(find.text('Name the collection'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Real Book',
      );
      await tester.enterText(find.byType(TextField), 'The Real Book');
      await tester.tap(find.text('Upload'));
      await _upload(tester);

      final collection = collections.collections.values.single;
      expect(collection.title, 'The Real Book');
      final autumn = scores.puts
          .singleWhere((put) => put.$2.contains('Autumn'))
          .$1;
      expect(collection.entries.map((entry) => entry.scoreId), [autumn]);
      expect(find.text('1 of 3 uploaded, 2 failed'), findsOneWidget);
      expect(router.current.name, UploadCollectionRoute.name);

      scores.refused.clear();
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(
            ListTile,
            'Real Book - 002 Blue Bossa.musicxml',
          ),
          matching: find.byTooltip('Try again'),
        ),
      );
      await _upload(tester);

      final bossa = scores.puts
          .lastWhere((put) => put.$2.contains('Blue Bossa'))
          .$1;
      expect(
        collections.collections[collection.id]!.entries.map(
          (entry) => entry.scoreId,
        ),
        [autumn, bossa],
      );
      final stored = await tester.runAsync(
        () => GetIt.I<CollectionsDatabase>().get(collection.id),
      );
      expect(stored!.entries, hasLength(2));

      await tester.tap(find.text('Open the collection'));
      await _upload(tester);
      expect(router.current.name, CollectionDetailRoute.name);
    },
  );

  testWidgets('is opened once every file in it is uploaded', (tester) async {
    final collections = TestCollectionsApi();
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      scores: TestScoresApi(),
      collections: collections,
      files: [
        scoreFile('autumn.musicxml', title: 'Autumn Leaves'),
        scoreFile('bossa.musicxml', title: 'Blue Bossa'),
      ],
    );
    final router = await _open(tester, const UploadCollectionRoute());

    await tester.tap(find.text('Choose the scores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload'));
    await _upload(tester);

    final collection = collections.collections.values.single;
    expect(collection.entries, hasLength(2));
    expect(router.current.name, CollectionDetailRoute.name);
    expect(
      router.current.params.optString('collectionId'),
      collection.id,
    );
  });

  testWidgets('sends no file when the collection cannot be made', (
    tester,
  ) async {
    final scores = TestScoresApi();
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      scores: scores,
      collections: TestCollectionsApi()..refusesCollections = true,
      files: [scoreFile('autumn.musicxml', title: 'Autumn Leaves')],
    );
    await _open(tester, const UploadCollectionRoute());

    await tester.tap(find.text('Choose the scores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload'));
    await _upload(tester);

    expect(find.text('Failed to create the collection'), findsOneWidget);
    expect(scores.puts, isEmpty);
  });
}
