import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/router.dart';
import 'package:score/storage/api_exception.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';
import '../../../test_uploads.dart';

const _viewer = {
  'sub': 'librarian',
  'roles': {'score_viewer': <String, dynamic>{}},
};

const _editor = {
  'sub': 'librarian',
  'roles': {
    'score_viewer': <String, dynamic>{},
    'score_editor': <String, dynamic>{},
  },
};

const _titles = {
  'autumn-leaves': 'Autumn Leaves',
  'blue-bossa': 'Blue Bossa',
  'caravan': 'Caravan',
};

final _book = Collection(
  id: 'book',
  title: 'The Real Book',
  description: '',
  entries: [
    for (final scoreId in _titles.keys)
      CollectionEntry(id: 'entry-$scoreId', scoreId: scoreId),
  ],
  sharedWith: const [],
  isOwner: true,
  canEdit: true,
  lastChangedAt: DateTime.utc(2026),
);

/// A server that keeps one collection until it is deleted, and deletes the
/// scores in it when asked to, except the ones it was told are in a set.
class _CollectionsApi() extends CollectionsApi {
  this : super(clientFactory: testClientFactory());

  bool deleted = false;

  /// Whether the scores were asked to go along.
  bool? withScores;

  bool refusesToDelete = false;

  final Set<String> inASet = {};

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<SyncChanges<Collection>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (
    changed: deleted ? const <Collection>[] : [_book],
    deleted: deleted
        ? [DeletedEntity(id: _book.id, deletedAt: DateTime.utc(2026, 2))]
        : const <DeletedEntity>[],
  );

  @override
  Future<Collection?> getCollection(String collectionId) async =>
      deleted ? null : _book;

  @override
  Future<CollectionCover?> getCover(
    Collection collection, {
    CollectionCover? kept,
  }) async => null;

  void _refuseIfTold() {
    if (refusesToDelete) {
      throw ApiException(
        message: 'nothing answered',
        statusCode: null,
        problem: null,
      );
    }
  }

  @override
  Future<void> deleteCollection(String collectionId) async {
    _refuseIfTold();
    deleted = true;
    withScores = false;
  }

  @override
  Future<({List<String> deleted, List<String> kept})>
  deleteCollectionWithItsScores(String collectionId) async {
    _refuseIfTold();
    deleted = true;
    withScores = true;
    final scoreIds = [for (final entry in _book.entries) entry.scoreId];
    return (
      deleted: [
        for (final id in scoreIds)
          if (!inASet.contains(id)) id,
      ],
      kept: [
        for (final id in scoreIds)
          if (inASet.contains(id)) id,
      ],
    );
  }
}

late _CollectionsApi _collections;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
  await tester.pump();
}

/// Opens the collection, from the list of collections, as its owner changes
/// it, and asks to delete it.
Future<void> _askToDelete(
  WidgetTester tester,
  Map<String, Object?> user,
) async {
  tester.view
    ..physicalSize = const Size(800, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _collections = _CollectionsApi();
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(user: user);
    await GetIt.I<CollectionsDatabase>().put(_book);
    for (final MapEntry(key: id, value: title) in _titles.entries) {
      await GetIt.I<ScoresDatabase>().put(
        Score(
          id: id,
          lastChangedAt: DateTime.utc(2026),
          fileLastChangedAt: DateTime.utc(2026),
          work: Work(title: title),
        ),
      );
    }
  });
  GetIt.I
    ..unregister<ScoresApi>()
    ..registerSingleton<ScoresApi>(TestScoresApi())
    ..unregister<CollectionsApi>()
    ..registerSingleton<CollectionsApi>(_collections);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: AppRouter().config(
        deepLinkBuilder: (_) => DeepLink([
          const CollectionsRoute(),
          CollectionDetailRoute(collectionId: _book.id),
        ]),
      ),
    ),
  );
  await _settle(tester);
  await tester.tap(find.byTooltip('Change the collection'));
  await _settle(tester);
  await tester.ensureVisible(find.text('Delete this collection'));
  await tester.tap(find.text('Delete this collection'));
  await tester.pumpAndSettle();
  expect(find.text('Delete this collection?'), findsOneWidget);
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.text('Delete'));
  await _settle(tester);
}

Finder get _withItsScores => find.text('Delete the scores in it as well');

Future<Set<String>> _scoresOnThisDevice(WidgetTester tester) async {
  final scores = await tester.runAsync(
    () => GetIt.I<ScoresDatabase>().getAll(),
  );
  return {for (final score in scores!) score.id};
}

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets(
    'does not offer the scores to somebody who may not delete them',
    (tester) async {
      await _askToDelete(tester, _viewer);

      expect(_withItsScores, findsNothing);
      expect(
        find.text('The scores in it stay where they are.'),
        findsOneWidget,
      );

      await _confirm(tester);

      expect(_collections.deleted, isTrue);
      expect(_collections.withScores, isFalse);
    },
  );

  testWidgets('keeps everything when it is kept', (tester) async {
    await _askToDelete(tester, _editor);

    await tester.tap(_withItsScores);
    await tester.pump();
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();

    expect(find.text('Delete this collection?'), findsNothing);
    expect(_collections.deleted, isFalse);
  });

  testWidgets('leaves the scores where they are unless asked to', (
    tester,
  ) async {
    await _askToDelete(tester, _editor);

    expect(_withItsScores, findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );

    await _confirm(tester);

    expect(_collections.deleted, isTrue);
    expect(_collections.withScores, isFalse);
    expect(await _scoresOnThisDevice(tester), _titles.keys.toSet());
  });

  testWidgets('deletes the scores in it, in the same request, when asked to', (
    tester,
  ) async {
    await _askToDelete(tester, _editor);

    await tester.tap(_withItsScores);
    await tester.pump();
    expect(find.textContaining('cannot be brought back'), findsOneWidget);
    await _confirm(tester);

    expect(_collections.deleted, isTrue);
    expect(_collections.withScores, isTrue);
    expect(await _scoresOnThisDevice(tester), isEmpty);
    expect(
      find.text('The collection and its 3 scores are deleted.'),
      findsOneWidget,
    );
  });

  testWidgets('keeps a score that is also in a set, and says which', (
    tester,
  ) async {
    await _askToDelete(tester, _editor);
    _collections.inASet.add('blue-bossa');

    await tester.tap(_withItsScores);
    await tester.pump();
    await _confirm(tester);

    expect(_collections.deleted, isTrue);
    expect(await _scoresOnThisDevice(tester), {'blue-bossa'});
    expect(
      find.textContaining(
        'The collection is deleted, and 2 of the 3 scores in it. One is '
        'kept, because it is also in a set or in another collection: '
        '"Blue Bossa".',
      ),
      findsOneWidget,
    );
  });

  testWidgets('deletes nothing when the server does not', (tester) async {
    await _askToDelete(tester, _editor);
    _collections.refusesToDelete = true;

    await tester.tap(_withItsScores);
    await tester.pump();
    await _confirm(tester);

    expect(_collections.deleted, isFalse);
    expect(await _scoresOnThisDevice(tester), _titles.keys.toSet());
    expect(
      find.textContaining('The collection could not be deleted'),
      findsOneWidget,
    );
    expect(find.text('The Real Book'), findsWidgets);
  });
}
