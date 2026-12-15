import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/widgets/collection_cover_image.dart';

import '../../../test_get_it.dart';

void main() {
  tearDown(() => GetIt.I.popScope());

  final png = Uint8List.fromList(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
    0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53, 0xDE, 0x00, 0x00, 0x00, //
    0x0C, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x38, 0xC0, 0xC0, 0x00, //
    0x00, 0x02, 0x44, 0x00, 0xC1, 0x93, 0x8C, 0x68, 0x22, 0x00, 0x00, 0x00, //
    0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82, //
  ]);

  Collection collectionWith(CollectionCover? cover) => Collection(
    id: 'c1',
    title: 'The Real Book',
    description: '',
    entries: const [],
    sharedWith: const [],
    isOwner: true,
    lastChangedAt: DateTime.utc(2026, 9),
    cover: cover,
  );

  Future<void> pumpCover(WidgetTester tester, Collection collection) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CollectionCoverImage(
            collection: collection,
            width: 56,
            height: 72,
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pump();
  }

  testWidgets('a cover on this device is drawn from here', (tester) async {
    await tester.runAsync(() async {
      await GetIt.I.registerForTesting();
      await GetIt.I<CollectionCovers>().write(
        sha256.convert(png).toString(),
        png,
      );
    });

    await pumpCover(
      tester,
      collectionWith(
        CollectionCover(
          digest: sha256.convert(png).toString(),
          mediaType: CollectionCover.png,
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('a collection without a cover is drawn without one', (
    tester,
  ) async {
    await tester.runAsync(() => GetIt.I.registerForTesting());

    await pumpCover(tester, collectionWith(null));

    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.collections_bookmark_outlined), findsOneWidget);
  });
}
