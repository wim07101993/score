import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/collections/widgets/collections_page.dart';

import 'package:score/router.dart';

import '../../../test_get_it.dart';

const _viewer = {
  'sub': 'player',
  'roles': {'score_viewer': <String, dynamic>{}},
};

Collection _collection(
  String id,
  String title, {
  String description = '',
  bool isOwner = true,
  bool canEdit = true,
}) => Collection(
  id: id,
  title: title,
  description: description,
  entries: const [],
  sharedWith: const [],
  isOwner: isOwner,
  canEdit: canEdit,
  lastChangedAt: DateTime.utc(2026),
);

Future<void> _show(WidgetTester tester) async {
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(user: _viewer);
    for (final collection in [
      _collection('1', 'Sunday mass'),
      _collection(
        '2',
        'Friday at the Lamb',
        description: 'the café gig',
        isOwner: false,
      ),
      _collection('3', 'Christmas concert', isOwner: false, canEdit: false),
    ]) {
      await GetIt.I<CollectionsDatabase>().put(collection);
    }
    // The page shows what the notifier holds, and the database tells it
    // about each put a moment later, outside the fake time pumped below.
    while (GetIt.I<CollectionsNotifier>().value.length < 3) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  });
  await tester.pumpWidget(const MaterialApp(home: CollectionsPage()));
  // Not pumpAndSettle: the page syncs with a server that is not there.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

List<String> _listed(WidgetTester tester) =>
    [
      for (final title in [
        'Christmas concert',
        'Friday at the Lamb',
        'Sunday mass',
      ])
        if (find.text(title).evaluate().isNotEmpty) title,
    ]..sort(
      (a, b) => tester
          .getTopLeft(find.text(a))
          .dy
          .compareTo(tester.getTopLeft(find.text(b)).dy),
    );

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets('lists the collections by title', (tester) async {
    await _show(tester);

    expect(_listed(tester), [
      'Christmas concert',
      'Friday at the Lamb',
      'Sunday mass',
    ]);
  });

  testWidgets('lists the collections of other people too, and marks the ones'
      ' that can be changed', (tester) async {
    await _show(tester);

    Finder on(String title, String mark) => find.descendant(
      of: find.ancestor(of: find.text(title), matching: find.byType(Card)),
      matching: find.text(mark),
    );
    expect(on('Sunday mass', 'yours'), findsOneWidget);
    expect(on('Friday at the Lamb', 'you can change it'), findsOneWidget);
    expect(find.text('Christmas concert'), findsOneWidget);
    expect(find.byType(Chip), findsNWidgets(2));
  });

  testWidgets('shows only the collections that match what is searched', (
    tester,
  ) async {
    await _show(tester);

    await tester.enterText(find.byType(TextField), 'cafe');
    await tester.pump();

    expect(_listed(tester), ['Friday at the Lamb']);
  });

  testWidgets('says so when no collection matches', (tester) async {
    await _show(tester);

    await tester.enterText(find.byType(TextField), 'wedding');
    await tester.pump();

    expect(_listed(tester), isEmpty);
    expect(find.text('No collection matches “wedding”.'), findsOneWidget);
  });

  testWidgets('puts the collection that was opened last on top', (
    tester,
  ) async {
    await _show(tester);
    final router = AppRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          deepLinkBuilder: (_) => DeepLink([
            const CollectionsRoute(),
            CollectionDetailRoute(collectionId: '1'),
          ]),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }

    await router.maybePop();
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      // Long enough for the page to have gone.
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(_listed(tester), [
      'Sunday mass',
      'Christmas concert',
      'Friday at the Lamb',
    ]);
  });
}
