import 'dart:io';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/scores/behaviours/delete_score.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_in_button.dart';
import 'package:score/features/scores/widgets/score_detail/score_metadata_editor.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/router.dart';
import 'package:score/storage/api_exception.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';

const _viewer = {
  'sub': 'player',
  'roles': {'score_viewer': <String, dynamic>{}},
};

const _editor = {
  'sub': 'librarian',
  'roles': {
    'score_viewer': <String, dynamic>{},
    'score_editor': <String, dynamic>{},
  },
};

Widget _app(AppRouter router, PageRouteInfo route) => MaterialApp.router(
  routerConfig: router.config(deepLinkBuilder: (_) => DeepLink([route])),
);

ScoreSet _set({
  required String id,
  required List<SetEntry> entries,
}) => ScoreSet(
  id: id,
  title: 'Friday',
  description: '',
  entries: entries,
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: DateTime.utc(2026),
);

Collection _collection({required List<CollectionEntry> entries}) => Collection(
  id: 'classics',
  title: 'Classics',
  description: '',
  entries: entries,
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: DateTime.utc(2026),
);

/// The server as far as deleting a score goes: it takes the delete, or refuses
/// it the way it was told to.
class _Api() extends ScoresApi {
  this : super(clientFactory: testClientFactory());

  final List<String> deleted = [];

  ApiException? refusal;

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<void> deleteScore(String scoreId) async {
    if (refusal case final refusal?) {
      throw refusal;
    }
    deleted.add(scoreId);
  }
}

void main() {
  tearDown(() => GetIt.I.popScope());

  for (final (screen, size) in [
    ('a tablet upright', const Size(800, 1200)),
    ('a tablet on its side', const Size(1200, 800)),
  ]) {
    testWidgets(
      'is played on the stand with how it is read here, and back, on $screen',
      (
        tester,
      ) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.runAsync(() async {
          await GetIt.I.registerForTesting(user: _viewer);
          await GetIt.I<ScoreDocuments>().write(
            'beethoven',
            File('../test/example_data/BeetAnGeSample.musicxml')
                .readAsStringSync(),
          );
          await GetIt.I<ScoresDatabase>().put(
            Score(
              id: 'beethoven',
              lastChangedAt: DateTime.utc(2026),
              work: const Work(title: 'Sample'),
            ),
          );
        });
        final router = AppRouter();
        await tester.pumpWidget(
          _app(router, ScoreDetailRoute(scoreId: 'beethoven')),
        );
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 10));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        }
        await tester.pump();

        await tester.tap(find.byTooltip('A semitone higher'));
        await tester.pump();
        expect(find.text('+1'), findsOneWidget);

        await tester.tap(find.text('Perform'));
        await tester.pumpAndSettle();
        expect(find.byType(ZoomInButton), findsOneWidget);
        expect(find.byTooltip('Open the details'), findsOneWidget);

        await tester.tap(find.byTooltip('Open the details'));
        await tester.pumpAndSettle();
        expect(find.text('+1'), findsOneWidget);
        await tester.tap(find.byTooltip('Close the details'));
        await tester.pumpAndSettle();

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byTooltip('Close the details'), findsOneWidget);
        expect(find.text('+1'), findsOneWidget);
        expect(router.stack, hasLength(1));
      },
    );
  }

  group('a song of a set on the stand', () {
    late AppRouter router;
    late String setId;
    late String entryId;

    Future<void> openPaperEntry(WidgetTester tester) async {
      await tester.runAsync(() => GetIt.I.registerForTesting(user: _viewer));
      setId = 'friday';
      entryId = 'birthday';
      await tester.runAsync(
        () => GetIt.I<SetsDatabase>().put(
          _set(
            id: setId,
            entries: [
              SetEntry(
                id: entryId,
                scoreId: null,
                description: 'Happy birthday',
                transposition: 0,
              ),
            ],
          ),
        ),
      );
      router = AppRouter();
      await tester.pumpWidget(
        _app(
          router,
          SetEntryRoute(setId: setId, entryId: entryId, isPerforming: true),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      await tester.pump();
      expect(find.text('This one is played from paper.'), findsOneWidget);
    }

    testWidgets('taken out of the set is no longer shown as in it', (
      tester,
    ) async {
      await openPaperEntry(tester);

      await tester.runAsync(() async {
        await GetIt.I<SetsDatabase>().put(_set(id: setId, entries: const []));
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pump();

      expect(find.text('This song is no longer in there.'), findsOneWidget);
    });

    testWidgets('scanned while it is open is put up as its score, in place', (
      tester,
    ) async {
      await openPaperEntry(tester);

      await tester.runAsync(() async {
        await GetIt.I<SetsDatabase>().put(
          _set(
            id: setId,
            entries: [
              SetEntry(
                id: entryId,
                scoreId: 'scanned',
                description: 'Happy birthday',
                transposition: 0,
              ),
            ],
          ),
        );
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pump();

      expect(find.text('This one is played from paper.'), findsNothing);
      expect(
        router.currentUrl,
        router.pathOf(
          SetEntryRoute(setId: setId, entryId: entryId, isPerforming: true),
        ),
      );
      expect(router.stack, hasLength(1));
      await tester.pump(const Duration(minutes: 1));
    });
  });

  testWidgets('a piece taken out of the collection is no longer shown', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await GetIt.I.registerForTesting(user: _viewer);
      await GetIt.I<ScoreDocuments>().write(
        'beethoven',
        File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
      );
      await GetIt.I<ScoresDatabase>().put(
        Score(
          id: 'beethoven',
          lastChangedAt: DateTime.utc(2026),
          work: const Work(title: 'Sample'),
        ),
      );
      await GetIt.I<CollectionsDatabase>().put(
        _collection(
          entries: const [CollectionEntry(id: 'first', scoreId: 'beethoven')],
        ),
      );
    });
    final router = AppRouter();
    await tester.pumpWidget(
      _app(
        router,
        CollectionEntryRoute(collectionId: 'classics', entryId: 'first'),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pump();
    expect(find.byType(ZoomInButton), findsOneWidget);

    await tester.runAsync(() async {
      await GetIt.I<CollectionsDatabase>().put(_collection(entries: const []));
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();

    expect(find.byType(ZoomInButton), findsNothing);
    expect(find.text('This piece is no longer in there.'), findsOneWidget);
  });
  testWidgets('names the instruments it is for, as the library does', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 1200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await GetIt.I.registerForTesting(user: _viewer);
      await GetIt.I<ScoreDocuments>().write(
        'beethoven',
        File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
      );
      await GetIt.I<ScoresDatabase>().put(
        Score(
          id: 'beethoven',
          lastChangedAt: DateTime.utc(2026),
          work: const Work(title: 'Sample'),
          instruments: const ['voice.vocals', 'keyboard.piano'],
        ),
      );
    });
    await tester.pumpWidget(
      _app(AppRouter(), ScoreDetailRoute(scoreId: 'beethoven')),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pump();

    expect(find.text('vocals'), findsOneWidget);
    expect(find.text('piano'), findsOneWidget);
    expect(find.text('keyboard.piano'), findsNothing);
  });

  for (final (who, user, mayChange) in [
    ('an editor', _editor, true),
    ('a viewer', _viewer, false),
  ]) {
    testWidgets('lets ${mayChange ? '' : 'no '}$who change the details', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1200, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await GetIt.I.registerForTesting(user: user);
        await GetIt.I<ScoreDocuments>().write(
          'beethoven',
          File(
            '../test/example_data/BeetAnGeSample.musicxml',
          ).readAsStringSync(),
        );
        await GetIt.I<ScoresDatabase>().put(
          Score(
            id: 'beethoven',
            lastChangedAt: DateTime.utc(2026),
            fileLastChangedAt: DateTime.utc(2026),
            work: const Work(title: 'Sample', number: 'Op. 98'),
            tags: const ['lied'],
          ),
        );
      });
      await tester.pumpWidget(
        _app(AppRouter(), ScoreDetailRoute(scoreId: 'beethoven')),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      await tester.pump();

      expect(find.text('Op. 98'), findsOneWidget);
      if (!mayChange) {
        expect(find.text('Change the details'), findsNothing);
        expect(find.byType(ScoreMetadataEditor), findsNothing);
        return;
      }

      await tester.tap(find.text('Change the details'));
      await tester.pump();

      expect(find.byType(ScoreMetadataEditor), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Op. 98'), findsOneWidget);
      expect(find.byTooltip('Take lied out'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(Duration.zero);
      await tester.pump();

      expect(find.byType(ScoreMetadataEditor), findsNothing);
      expect(find.text('Change the details'), findsOneWidget);
    });
  }

  // Handing a score on takes no more than reading it does: whoever may read
  // the library may make a link to a score of it. What the link does is the
  // links feature's to say; that it is offered here is this page's.
  for (final (who, user) in [('a viewer', _viewer), ('an editor', _editor)]) {
    testWidgets('offers $who a link to share the score by', (tester) async {
      tester.view
        ..physicalSize = const Size(1200, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await GetIt.I.registerForTesting(user: user);
        await GetIt.I<ScoreDocuments>().write(
          'beethoven',
          File(
            '../test/example_data/BeetAnGeSample.musicxml',
          ).readAsStringSync(),
        );
        await GetIt.I<ScoresDatabase>().put(
          Score(
            id: 'beethoven',
            lastChangedAt: DateTime.utc(2026),
            fileLastChangedAt: DateTime.utc(2026),
            work: const Work(title: 'Sample'),
          ),
        );
      });
      await tester.pumpWidget(
        _app(AppRouter(), ScoreDetailRoute(scoreId: 'beethoven')),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      await tester.pump();

      expect(find.text('Share a link'), findsOneWidget);
    });
  }

  group('deleting the score', () {
    late _Api api;
    late AppRouter router;

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      await tester.pump();
    }

    /// The score's page, opened from the list of scores the way somebody
    /// browsing the library gets there, with the server as [api].
    Future<void> openScore(
      WidgetTester tester,
      Map<String, Object?> user,
    ) async {
      tester.view
        ..physicalSize = const Size(1200, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      api = _Api();
      await tester.runAsync(() async {
        await GetIt.I.registerForTesting(user: user);
        await GetIt.I<ScoreDocuments>().write(
          'beethoven',
          File(
            '../test/example_data/BeetAnGeSample.musicxml',
          ).readAsStringSync(),
        );
        await GetIt.I<ScoresDatabase>().put(
          Score(
            id: 'beethoven',
            lastChangedAt: DateTime.utc(2026),
            fileLastChangedAt: DateTime.utc(2026),
            work: const Work(title: 'Sample'),
          ),
        );
        GetIt.I
          ..unregister<DeleteScore>()
          ..registerFactory(
            () => DeleteScore(
              api: api,
              db: GetIt.I(),
              documents: GetIt.I(),
            ),
          );
      });
      router = AppRouter();
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router.config(
            deepLinkBuilder: (_) => DeepLink([
              const ScoresRoute(),
              ScoreDetailRoute(scoreId: 'beethoven'),
            ]),
          ),
        ),
      );
      await settle(tester);
    }

    Future<void> askToDelete(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Delete this score'));
      await tester.tap(find.text('Delete this score'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this score?'), findsOneWidget);
    }

    Future<bool> isStillThere(WidgetTester tester) async {
      final (score, document) = (await tester.runAsync(
        () async => (
          await GetIt.I<ScoresDatabase>().get('beethoven'),
          await GetIt.I<ScoreDocuments>().read('beethoven'),
        ),
      ))!;
      return score != null && document != null;
    }

    testWidgets('is not offered to a viewer', (tester) async {
      await openScore(tester, _viewer);

      expect(find.text('Sample'), findsWidgets);
      expect(find.text('Delete this score'), findsNothing);
    });

    testWidgets('is offered to an editor, and asks first', (tester) async {
      await openScore(tester, _editor);

      await askToDelete(tester);
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();

      expect(find.text('Delete this score?'), findsNothing);
      expect(api.deleted, isEmpty);
      expect(await isStillThere(tester), isTrue);
      expect(router.current.name, ScoreDetailRoute.name);
    });

    testWidgets('once confirmed, deletes it and goes back to the list', (
      tester,
    ) async {
      await openScore(tester, _editor);

      await askToDelete(tester);
      await tester.tap(find.text('Delete'));
      await settle(tester);
      await tester.pumpAndSettle();

      expect(api.deleted, ['beethoven']);
      expect(await isStillThere(tester), isFalse);
      expect(router.current.name, ScoresRoute.name);
    });

    testWidgets('that the server refuses says why, and deletes nothing', (
      tester,
    ) async {
      await openScore(tester, _editor);
      api.refusal = ScoreInUseException(
        sets: ['Friday'],
        collections: [],
        otherSets: 0,
        otherCollections: 1,
        problem: null,
      );

      await askToDelete(tester);
      await tester.tap(find.text('Delete'));
      await settle(tester);

      expect(
        find.text(
          'The score could not be deleted: This score is in the set "Friday"'
          ' and a collection of somebody else. Take it out of those before'
          ' deleting it.',
        ),
        findsOneWidget,
      );
      expect(await isStillThere(tester), isTrue);
      expect(router.current.name, ScoreDetailRoute.name);
    });
  });
}
