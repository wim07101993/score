import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/router.dart';

import '../../../test_get_it.dart';

const _viewer = {
  'sub': 'player',
  'roles': {'score_viewer': <String, dynamic>{}},
};

Collection _collection(
  String title, {
  required bool isOwner,
  required bool isPublic,
  required bool isSharedWithCaller,
}) => Collection(
  id: title,
  title: title,
  description: '',
  entries: const [],
  sharedWith: const [],
  isOwner: isOwner,
  isPublic: isPublic,
  isSharedWithCaller: isSharedWithCaller,
  lastChangedAt: DateTime.utc(2026),
);

void main() {
  setUp(() async {
    await GetIt.I.registerForTesting(user: _viewer);
    await GetIt.I<CollectionsDatabase>().putAll([
      _collection(
        'Mine, public',
        isOwner: true,
        isPublic: true,
        isSharedWithCaller: false,
      ),
      _collection(
        'Shared with me, public',
        isOwner: false,
        isPublic: true,
        isSharedWithCaller: true,
      ),
      _collection(
        "Somebody else's, public",
        isOwner: false,
        isPublic: true,
        isSharedWithCaller: false,
      ),
      _collection(
        'Shared with me',
        isOwner: false,
        isPublic: false,
        isSharedWithCaller: true,
      ),
    ]);
  });

  tearDown(() => GetIt.I.popScope());

  Future<void> open(WidgetTester tester, PageRouteInfo route) async {
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: AppRouter().config(
          deepLinkBuilder: (_) => DeepLink([route]),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pump();
  }

  testWidgets(
    'the public collections are the ones that are neither ours nor shared with'
    ' us',
    (tester) async {
      await open(tester, const PublicCollectionsRoute());

      expect(find.text("Somebody else's, public"), findsOneWidget);
      expect(find.text('Mine, public'), findsNothing);
      expect(find.text('Shared with me, public'), findsNothing);
      expect(find.text('Shared with me'), findsNothing);
    },
  );

  testWidgets(
    'the list of collections is the ones that are ours or shared with us',
    (tester) async {
      await open(tester, const CollectionsRoute());

      expect(find.text('Mine, public'), findsOneWidget);
      expect(find.text('Shared with me, public'), findsOneWidget);
      expect(find.text('Shared with me'), findsOneWidget);
      expect(find.text("Somebody else's, public"), findsNothing);
    },
  );
}
