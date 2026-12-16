import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/sets/behaviours/get_set_poster.dart';
import 'package:score/features/sets/behaviours/refresh_set_poster.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/widgets/set_poster_image.dart';

import '../../../test_api.dart';

/// A PNG of one pixel.
final _picture = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

ScoreSet _set({bool hasPoster = true, DateTime? lastChangedAt}) => ScoreSet(
  id: 'gig',
  title: 'Zomerbar',
  description: '',
  entries: const [],
  sharedWith: const [],
  isOwner: false,
  hasPoster: hasPoster,
  lastChangedAt: lastChangedAt ?? DateTime.utc(2026),
);

/// A server that is not there, so that what is drawn is what was kept.
class _Offline() extends SetsApi {
  this : super(clientFactory: testClientFactory());

  @override
  Future<bool> canBeReached() async => false;
}

void main() {
  late InMemorySetPosters posters;

  setUp(() async {
    posters = InMemorySetPosters();
    await posters.write((
      setId: 'gig',
      etag: '"kept"',
      setLastChangedAt: DateTime.utc(2026),
    ), _picture);
    GetIt.I.pushNewScope();
    GetIt.I.registerFactory(
      () => GetSetPoster(
        posters: posters,
        refresh: RefreshSetPoster(posters: posters, api: _Offline()),
      ),
    );
  });

  tearDown(() => GetIt.I.popScope());

  Future<void> show(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: SizedBox(width: 72, height: 102, child: child)),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('a poster this device kept is drawn from it', (tester) async {
    await show(tester, SetPosterImage(set: _set()));

    expect(find.bySemanticsLabel('Poster of Zomerbar'), findsOneWidget);
  });

  testWidgets('a poster kept from before the set changed is still drawn'
      ' without a network', (tester) async {
    await show(
      tester,
      SetPosterImage(set: _set(lastChangedAt: DateTime.utc(2026, 7))),
    );

    expect(find.bySemanticsLabel('Poster of Zomerbar'), findsOneWidget);
  });

  testWidgets('a set without a poster is a plain sheet', (tester) async {
    await show(tester, SetPosterImage(set: _set(hasPoster: false)));

    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.image_outlined), findsOneWidget);
  });

  testWidgets('a poster that is put up is drawn', (tester) async {
    await show(tester, SetPosterImage(set: _set(hasPoster: false)));
    expect(find.byType(Image), findsNothing);

    await show(tester, SetPosterImage(set: _set()));

    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('a poster that is taken down is no longer drawn', (tester) async {
    await show(tester, SetPosterImage(set: _set()));
    expect(find.byType(Image), findsOneWidget);

    await show(tester, SetPosterImage(set: _set(hasPoster: false)));

    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a poster is held up on the whole screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showSetPoster(context, _set()),
            child: const Text('Show'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Poster of Zomerbar'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Poster of Zomerbar'), findsNothing);
  });
}
