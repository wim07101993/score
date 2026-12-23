import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/collections/widgets/delete_collection_button.dart';
import 'package:score/router.dart';
import 'package:score/widgets/shared_with_field.dart';

import '../../../test_get_it.dart';

Future<void> _open(
  WidgetTester tester, {
  required bool isOwner,
  required bool canEdit,
}) async {
  // High enough for all of the page: what is below the edge is not built, and
  // would look the same as what is not there.
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(
      user: {
        'sub': 'player',
        'roles': {'score_viewer': <String, dynamic>{}},
      },
    );
    await GetIt.I<CollectionsDatabase>().put(
      Collection(
        id: 'it',
        title: 'Standards',
        description: '',
        entries: const [],
        sharedWith: const [],
        isOwner: isOwner,
        canEdit: canEdit,
        lastChangedAt: DateTime.utc(2026),
      ),
    );
    while (GetIt.I<CollectionsNotifier>().value.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  });
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: AppRouter().config(
        deepLinkBuilder: (_) =>
            DeepLink([CollectionDetailRoute(collectionId: 'it')]),
      ),
    ),
  );
  // Not pumpAndSettle: the page syncs with a server that is not there.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
  await tester.pump();
}

// An empty collection opens ready to be filled, for whoever may change it.
void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets('the owner changes it, shares it and deletes it', (tester) async {
    await _open(tester, isOwner: true, canEdit: true);

    expect(find.byTooltip('Done changing it'), findsOneWidget);
    expect(find.byType(SharedWithField, skipOffstage: false), findsOneWidget);
    expect(
      find.byType(DeleteCollectionButton, skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('somebody it is shared with only changes it', (tester) async {
    await _open(tester, isOwner: false, canEdit: true);

    expect(find.byTooltip('Done changing it'), findsOneWidget);
    expect(find.byType(SharedWithField, skipOffstage: false), findsNothing);
    expect(
      find.byType(DeleteCollectionButton, skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('anybody else only reads it', (tester) async {
    await _open(tester, isOwner: false, canEdit: false);

    expect(find.text('read only'), findsOneWidget);
    expect(find.byTooltip('Done changing it'), findsNothing);
    expect(find.byTooltip('Change the collection'), findsNothing);
  });
}
