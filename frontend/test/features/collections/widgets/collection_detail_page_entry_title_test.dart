import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/collections/widgets/collection_entry_title_field.dart';
import 'package:score/features/collections/widgets/remove_collection_entry_button.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/scores/widgets/score_list/filter/score_search_field.dart';
import 'package:score/features/scores/widgets/score_list/score_card.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/router.dart';
import 'package:score/widgets/semitone_up_button.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';
import '../../../test_uploads.dart';

const _owner = {
  'sub': 'librarian',
  'roles': {'score_viewer': <String, dynamic>{}},
};

Collection _book({String title = ''}) => Collection(
  id: 'book',
  title: 'Chansons',
  description: '',
  entries: [
    CollectionEntry(id: 'autumn', scoreId: 'Autumn Leaves', title: title),
    const CollectionEntry(id: 'blue', scoreId: 'Blue Bossa'),
  ],
  sharedWith: const [],
  isOwner: true,
  canEdit: true,
  lastChangedAt: DateTime.utc(2026),
);

class _Api(final Collection collection) extends CollectionsApi {
  this : super(clientFactory: testClientFactory());

  final List<Map<String, Object?>> written = [];

  /// What was asked, in the order it was asked in.
  final List<String> requests = [];

  /// While set, an entry is only written once it is done.
  Completer<void>? answer;

  bool isRefusing = false;

  /// While set, an entry is only deleted once it is done.
  Completer<void>? deleted;

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<SyncChanges<Collection>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (changed: [collection], deleted: const <DeletedEntity>[]);

  @override
  Future<Collection?> getCollection(String collectionId) async => collection;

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
    written.add(writeEntry);
    requests.add('put $entryId');
    await answer?.future;
    if (isRefusing) {
      throw Exception('refused');
    }
    return CollectionEntry(
      id: entryId,
      scoreId:
          writeEntry['score_id'] as String? ??
          collection.entries
              .singleWhere((entry) => entry.id == entryId)
              .scoreId,
      title: writeEntry['title'] as String? ?? '',
      transposition: writeEntry['transposition'] as int? ?? 0,
    );
  }

  @override
  Future<void> deleteEntry(String collectionId, String entryId) async {
    requests.add('delete $entryId');
    await deleted?.future;
    if (isRefusing) {
      throw Exception('refused');
    }
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
  await tester.pump();
}

Future<_Api> _open(
  WidgetTester tester,
  Collection collection, {
  bool hasScores = true,
}) async {
  tester.view
    ..physicalSize = const Size(800, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(user: _owner);
    await GetIt.I<CollectionsDatabase>().put(collection);
    for (final entry
        in hasScores ? collection.entries : const <CollectionEntry>[]) {
      await GetIt.I<ScoresDatabase>().put(
        Score(
          id: entry.scoreId,
          lastChangedAt: DateTime.utc(2026),
          work: Work(title: entry.scoreId),
        ),
      );
    }
  });
  final api = _Api(collection);
  GetIt.I
    ..unregister<ScoresApi>()
    ..registerSingleton<ScoresApi>(TestScoresApi())
    ..unregister<CollectionsApi>()
    ..registerSingleton<CollectionsApi>(api);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: AppRouter().config(
        deepLinkBuilder: (_) =>
            DeepLink([CollectionDetailRoute(collectionId: collection.id)]),
      ),
    ),
  );
  await _settle(tester);
  return api;
}

List<String> _scoreTitlesOnCards(WidgetTester tester) => tester
    .widgetList<ScoreCard>(find.byType(ScoreCard))
    .map((card) => card.score.title)
    .toList();

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets('a piece is listed and found by its title in the collection', (
    tester,
  ) async {
    await _open(tester, _book(title: 'Les feuilles mortes'));

    expect(_scoreTitlesOnCards(tester), ['Blue Bossa', 'Autumn Leaves']);
    expect(find.text('Les feuilles mortes'), findsOneWidget);
    expect(find.text('Autumn Leaves'), findsOneWidget);
    expect(find.text('Blue Bossa'), findsOneWidget);

    await tester.enterText(find.byType(ScoreSearchField), 'feuilles');
    await tester.pump();
    expect(_scoreTitlesOnCards(tester), ['Autumn Leaves']);

    await tester.enterText(find.byType(ScoreSearchField), 'autumn');
    await tester.pump();
    expect(_scoreTitlesOnCards(tester), ['Autumn Leaves']);
  });

  testWidgets('the title of its score is not repeated', (tester) async {
    await _open(tester, _book(title: 'Autumn Leaves'));

    expect(find.text('Autumn Leaves'), findsOneWidget);
  });

  testWidgets('a piece is given a title by whoever changes the collection', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);

    final field = find.byType(CollectionEntryTitleField);
    expect(field, findsNWidgets(2));
    await tester.enterText(field.first, 'Les feuilles mortes');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await _settle(tester);

    expect(api.written.single, {'title': 'Les feuilles mortes'});
    final stored = await tester.runAsync(
      () => GetIt.I<CollectionsDatabase>().get('book'),
    );
    expect(
      stored!.entries.singleWhere((entry) => entry.id == 'autumn').title,
      'Les feuilles mortes',
    );
  });

  Finder inCardOf(String scoreTitle, Type button) => find.descendant(
    of: find
        .ancestor(of: find.text(scoreTitle), matching: find.byType(Card))
        .first,
    matching: find.byType(button),
  );

  testWidgets('a piece stays where it is when it is given a title', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    final up = tester.getCenter(
      inCardOf('Autumn Leaves', SemitoneUpButton).first,
    );

    await tester.enterText(
      find.byType(CollectionEntryTitleField).first,
      'Les feuilles mortes',
    );
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(up);
      await _settle(tester);
    }
    await tester.pump(const Duration(milliseconds: 600));
    await _settle(tester);

    expect(api.requests, everyElement('put autumn'));
    expect(api.written.last['transposition'], 3);
  });

  testWidgets('a piece is taken out while its title is still being written', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    api.answer = Completer<void>();
    final remove = inCardOf('Autumn Leaves', RemoveCollectionEntryButton);

    await tester.enterText(
      find.byType(CollectionEntryTitleField).first,
      'Les feuilles mortes',
    );
    final finger = await tester.startGesture(tester.getCenter(remove));
    await tester.pump(const Duration(milliseconds: 80));
    await finger.up();
    await _settle(tester);
    expect(api.requests, ['put autumn', 'delete autumn']);
    expect(find.byType(CollectionEntryTitleField), findsOneWidget);

    api.answer!.complete();
    await _settle(tester);
    expect(find.byType(CollectionEntryTitleField), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a piece with a title still says its score is not here', (
    tester,
  ) async {
    await _open(
      tester,
      _book(title: 'Les feuilles mortes'),
      hasScores: false,
    );

    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Les feuilles mortes'),
        matching: find.text('Not on this device yet'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a piece is found by its title among the ones to add', (
    tester,
  ) async {
    await _open(tester, _book(title: 'Les feuilles mortes'));
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);

    await tester.enterText(find.byType(ScoreSearchField), 'feuilles');
    await tester.pump();

    expect(_scoreTitlesOnCards(tester), ['Autumn Leaves']);
    expect(
      find.descendant(
        of: find.byType(ScoreCard),
        matching: find.text('Les feuilles mortes'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a piece that is being taken out shows it and says if it fails', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    api
      ..isRefusing = true
      ..deleted = Completer<void>();

    await tester.tap(inCardOf('Autumn Leaves', RemoveCollectionEntryButton));
    await _settle(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester
          .widget<CollectionEntryTitleField>(
            find.byType(CollectionEntryTitleField).first,
          )
          .enabled,
      isFalse,
    );

    unawaited(
      tester
          .element(find.byType(CollectionEntryTitleField).first)
          .router
          .replaceAll([const CollectionsRoute()]),
    );
    await _settle(tester);
    await tester.pump(const Duration(seconds: 1));
    api.deleted!.complete();
    await _settle(tester);

    expect(api.requests, ['delete autumn']);
    expect(find.textContaining('could not be taken out'), findsOneWidget);
  });

  testWidgets('a title that is refused is still there to be tried again', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    api.isRefusing = true;
    await tester.enterText(
      find.byType(CollectionEntryTitleField).first,
      'Les feuilles mortes',
    );
    await tester.tap(find.byTooltip('Done changing it'));
    await _settle(tester);
    expect(find.text('Les feuilles mortes'), findsOneWidget);
    expect(find.byType(CollectionEntryTitleField), findsNWidgets(2));

    api.isRefusing = false;
    await tester.tap(find.byTooltip('Done changing it'));
    await _settle(tester);
    expect(find.byType(CollectionEntryTitleField), findsNothing);
    expect(find.text('Les feuilles mortes'), findsOneWidget);
  });

  testWidgets('what is being typed is written before the window closes', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    api.answer = Completer<void>();
    await tester.enterText(
      find.byType(CollectionEntryTitleField).first,
      'Les feuilles mortes',
    );

    AppExitResponse? response;
    unawaited(
      tester.binding.handleRequestAppExit().then((it) => response = it),
    );
    await _settle(tester);
    expect(api.written, [
      {'title': 'Les feuilles mortes'},
    ]);
    expect(response, isNull);

    api.answer!.complete();
    await _settle(tester);
    expect(response, AppExitResponse.exit);
  });

  testWidgets('the window does not stay open for a server that is silent', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    api.answer = Completer<void>();
    await tester.enterText(
      find.byType(CollectionEntryTitleField).first,
      'Les feuilles mortes',
    );

    AppExitResponse? response;
    unawaited(
      tester.binding.handleRequestAppExit().then((it) => response = it),
    );
    await _settle(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(response, AppExitResponse.exit);

    api.answer!.complete();
    await _settle(tester);
  });

  testWidgets('a later title is sent once the earlier one is answered', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    api.answer = Completer<void>();
    for (final title in ['one', 'two']) {
      await tester.enterText(
        find.byType(CollectionEntryTitleField).first,
        title,
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(tester);
    }
    expect(api.written, [
      {'title': 'one'},
    ]);

    api.answer!.complete();
    await _settle(tester);
    expect(api.written, [
      {'title': 'one'},
      {'title': 'two'},
    ]);
  });

  testWidgets('a title stored with spaces around it is not written again', (
    tester,
  ) async {
    final api = await _open(tester, _book(title: ' La mer '));
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    await tester.tap(find.byTooltip('Done changing it'));
    await _settle(tester);

    expect(find.byType(CollectionEntryTitleField), findsNothing);
    expect(api.requests, isEmpty);
  });

  testWidgets('a piece that could not be taken out can still be changed', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    api.isRefusing = true;
    await tester.tap(inCardOf('Autumn Leaves', RemoveCollectionEntryButton));
    await _settle(tester);

    api.isRefusing = false;
    await tester.enterText(
      find.byType(CollectionEntryTitleField).first,
      'Les feuilles mortes',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await _settle(tester);

    expect(api.requests, ['delete autumn', 'put autumn']);
  });

  testWidgets('a title that was not written as the page closed is told', (
    tester,
  ) async {
    final api = await _open(tester, _book());
    await tester.tap(find.byTooltip('Change the collection'));
    await _settle(tester);
    api
      ..isRefusing = true
      ..answer = Completer<void>();
    await tester.enterText(
      find.byType(CollectionEntryTitleField).first,
      'Les feuilles mortes',
    );

    unawaited(
      tester
          .element(find.byType(CollectionEntryTitleField).first)
          .router
          .replaceAll([const CollectionsRoute()]),
    );
    await _settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);

    expect(find.byType(CollectionEntryTitleField), findsNothing);
    expect(api.requests, ['put autumn']);
    expect(find.textContaining('could not be put'), findsNothing);

    api.answer!.complete();
    await _settle(tester);
    expect(find.textContaining('could not be put'), findsWidgets);
  });
}
