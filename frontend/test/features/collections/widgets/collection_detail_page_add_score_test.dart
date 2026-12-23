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
import 'package:score/features/scores/widgets/score_list/filter/score_search_field.dart';
import 'package:score/features/scores/widgets/score_list/score_card.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/router.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';
import '../../../test_uploads.dart';

const _owner = {
  'sub': 'librarian',
  'roles': {'score_viewer': <String, dynamic>{}},
};

/// In the order of the scores list: the last viewed first, and the ones that
/// were never viewed after them, by title.
const _titles = [
  'Night and Day',
  'Misty',
  'Autumn Leaves',
  'Blue Bossa',
  'Caravan',
  'Donna Lee',
  'Embraceable You',
];

/// How many of [_titles], from the first, were viewed.
const _viewed = 2;

final _book = Collection(
  id: 'book',
  title: 'The Real Book',
  description: '',
  entries: const [],
  sharedWith: const [],
  isOwner: true,
  canEdit: true,
  lastChangedAt: DateTime.utc(2026),
);

class _Api() extends CollectionsApi {
  this : super(clientFactory: testClientFactory());

  final List<String> added = [];

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<SyncChanges<Collection>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (changed: [_book], deleted: const <DeletedEntity>[]);

  @override
  Future<Collection?> getCollection(String collectionId) async => _book;

  @override
  Future<CollectionCover?> getCover(
    Collection collection, {
    CollectionCover? kept,
  }) async => null;

  @override
  Future<CollectionEntry> putEntry(
    String collectionId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    final scoreId = writeEntry['score_id']! as String;
    added.add(scoreId);
    return CollectionEntry(id: entryId, scoreId: scoreId);
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
  await tester.pump();
}

/// Opens the collection, with [_titles] on this device. It is empty, so it opens as its
/// owner changes it.
Future<_Api> _change(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(800, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(user: _owner);
    await GetIt.I<CollectionsDatabase>().put(_book);
    for (final (index, title) in _titles.indexed) {
      await GetIt.I<ScoresDatabase>().put(
        Score(
          id: title,
          lastChangedAt: DateTime.utc(2026),
          lastViewedAt: index < _viewed
              ? DateTime.utc(2026, 2, 9 - index)
              : null,
          work: Work(title: title),
        ),
      );
    }
  });
  final api = _Api();
  GetIt.I
    ..unregister<ScoresApi>()
    ..registerSingleton<ScoresApi>(TestScoresApi())
    ..unregister<CollectionsApi>()
    ..registerSingleton<CollectionsApi>(api);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: AppRouter().config(
        deepLinkBuilder: (_) =>
            DeepLink([CollectionDetailRoute(collectionId: _book.id)]),
      ),
    ),
  );
  await _settle(tester);
  return api;
}

/// The scores that are offered, in the order they are offered in.
List<String> _offered(WidgetTester tester) => tester
    .widgetList<ScoreCard>(find.byType(ScoreCard))
    .map((card) => card.score.title)
    .toList();

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets('offers the first five scores of the scores list', (
    tester,
  ) async {
    await _change(tester);

    expect(_offered(tester), _titles.take(5));
  });

  testWidgets('finds a score that is not among the first five', (tester) async {
    await _change(tester);

    await tester.enterText(find.byType(ScoreSearchField), 'embrace');
    await _settle(tester);

    expect(_offered(tester), ['Embraceable You']);
  });

  testWidgets('puts a score into the collection once, and marks it', (
    tester,
  ) async {
    final api = await _change(tester);

    await tester.tap(find.byTooltip('Add to this collection').at(1));
    await _settle(tester);

    expect(api.added, ['Misty']);
    final alreadyIn = find.byTooltip('Already in this collection');
    expect(
      find.ancestor(
        of: alreadyIn,
        matching: find.widgetWithText(ScoreCard, 'Misty'),
      ),
      findsOneWidget,
    );

    await tester.tap(alreadyIn);
    await tester.pump(const Duration(seconds: 2));

    expect(api.added, ['Misty']);
  });
}
