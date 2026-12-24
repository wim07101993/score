import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sets/widgets/sets_page.dart';

import 'package:score/router.dart';

import '../../../test_get_it.dart';

const _viewer = {
  'sub': 'player',
  'roles': {'score_viewer': <String, dynamic>{}},
};

ScoreSet _set(String id, String title, {String description = ''}) => ScoreSet(
  id: id,
  title: title,
  description: description,
  entries: const [],
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: DateTime.utc(2026),
);

Future<void> _show(WidgetTester tester) async {
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(user: _viewer);
    for (final set in [
      _set('1', 'Sunday mass'),
      _set('2', 'Friday at the Lamb', description: 'the café gig'),
      _set('3', 'Christmas concert'),
    ]) {
      await GetIt.I<SetsDatabase>().put(set);
    }
    // The page shows what the notifier holds, and the database tells it
    // about each put a moment later, outside the fake time pumped below.
    while (GetIt.I<SetsNotifier>().value.length < 3) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  });
  await tester.pumpWidget(const MaterialApp(home: SetsPage()));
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

  testWidgets('lists the sets by title', (tester) async {
    await _show(tester);

    expect(_listed(tester), [
      'Christmas concert',
      'Friday at the Lamb',
      'Sunday mass',
    ]);
  });

  testWidgets('shows only the sets that match what is searched', (
    tester,
  ) async {
    await _show(tester);

    await tester.enterText(find.byType(TextField), 'cafe');
    await tester.pump();

    expect(_listed(tester), ['Friday at the Lamb']);
  });

  testWidgets('says so when no set matches', (tester) async {
    await _show(tester);

    await tester.enterText(find.byType(TextField), 'wedding');
    await tester.pump();

    expect(_listed(tester), isEmpty);
    expect(find.text('No set matches “wedding”.'), findsOneWidget);
  });

  testWidgets('shows only the favourites when that is asked', (tester) async {
    await _show(tester);

    await tester.tap(find.byTooltip('Show only your favourites'));
    await tester.pump();
    expect(_listed(tester), isEmpty);
    expect(
      find.text('No favourites yet. The star on a set makes it one.'),
      findsOneWidget,
    );

    await tester.runAsync(() async {
      await GetIt.I<SetsDatabase>().updateExisting(
        '2',
        (set) => set.copyWith(isFavourite: true),
      );
      while (!GetIt.I<SetsNotifier>().getSet('2')!.isFavourite) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
    });
    await tester.pump();
    expect(_listed(tester), ['Friday at the Lamb']);

    await tester.enterText(find.byType(TextField), 'mass');
    await tester.pump();
    expect(find.text('No favourite set matches “mass”.'), findsOneWidget);
  });

  testWidgets('puts the set that was opened last on top', (tester) async {
    await _show(tester);
    final router = AppRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          deepLinkBuilder: (_) =>
              DeepLink([const SetsRoute(), SetDetailRoute(setId: '1')]),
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
