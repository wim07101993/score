import 'dart:io';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/annotations/pencil_color.dart';
import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/notation/widgets/annotation_layer.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/router.dart';
import 'package:score/storage/api_exception.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';

const _viewer = {
  'sub': 'player',
  'roles': {'score_viewer': <String, dynamic>{}},
};

final _gig = ScoreSet(
  id: 'friday',
  title: 'Friday',
  description: '',
  entries: const [
    SetEntry(
      id: 'opener',
      scoreId: 'beethoven',
      description: '',
      transposition: 0,
    ),
  ],
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: DateTime.utc(2026),
);

class _Api() extends SetsApi {
  this : super(clientFactory: testClientFactory());

  final List<List<Stroke>> written = [];
  bool isOffline = false;

  @override
  Future<bool> canBeReached() async => false;

  List<Stroke> strokes = const [];

  @override
  Future<ScoreSet?> getSet(String setId) async {
    if (isOffline) {
      throw ApiException(
        message: 'nothing answered',
        statusCode: null,
        problem: null,
      );
    }
    return _gig.copyWith(
      entries: [_gig.entries.single.copyWith(strokes: strokes)],
    );
  }

  @override
  Future<List<Stroke>> putEntryAnnotations(
    String setId,
    String entryId,
    List<Stroke> strokes,
  ) async {
    expect((setId, entryId), ('friday', 'opener'));
    written.add(strokes);
    return this.strokes = strokes;
  }
}

void main() {
  late _Api api;

  tearDown(() => GetIt.I.popScope());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pump();
  }

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(800, 1200),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _Api();
    await tester.runAsync(() async {
      await GetIt.I.registerForTesting(user: _viewer);
      GetIt.I.unregister<SetsApi>();
      GetIt.I.registerSingleton<SetsApi>(api);
      await GetIt.I<ScoreDocuments>().write(
        'beethoven',
        File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
      );
      await GetIt.I<ScoresDatabase>().put(
        Score(id: 'beethoven', lastChangedAt: DateTime.utc(2026)),
      );
      await GetIt.I<SetsDatabase>().put(_gig);
    });
    final router = AppRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          deepLinkBuilder: (_) => DeepLink([
            SetEntryRoute(
              setId: 'friday',
              entryId: 'opener',
              isPerforming: true,
            ),
          ]),
        ),
      ),
    );
    await settle(tester);
    await tester.pumpAndSettle();
  }

  Future<void> draw(WidgetTester tester, double y) async {
    await tester.dragFrom(Offset(300, y), const Offset(100, 0));
    await tester.pump();
  }

  List<Stroke> onScreen(WidgetTester tester) => tester
      .widget<AnnotationLayer>(find.byType(AnnotationLayer))
      .annotations
      .strokes;

  testWidgets('what is drawn is kept, on the server and on the device', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('Draw on the score'));
    await tester.pumpAndSettle();
    await draw(tester, 300);
    await draw(tester, 500);
    expect(api.written, isEmpty, reason: 'the pencil is still moving');

    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    expect(api.written, hasLength(1));
    expect(api.written.single, hasLength(2));
    final kept = await tester.runAsync(
      () => GetIt.I<SetsDatabase>().get('friday'),
    );
    expect(kept!.entries.single.strokes, api.written.single);
    expect(onScreen(tester), api.written.single);

    await tester.tap(find.byTooltip('Undo'));
    await tester.tap(find.byTooltip('Stop drawing'));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(api.written.last, hasLength(1));
    expect(find.byTooltip('Draw on the score'), findsOneWidget);
  });

  testWidgets('a picked colour is drawn with, and still in hand next time', (
    tester,
  ) async {
    await open(tester, size: const Size(360, 780));
    await tester.tap(find.byTooltip('Draw on the score'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Erase'));
    await tester.tap(find.byTooltip('Colour of the pencil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Red'));
    await tester.pumpAndSettle();
    await settle(tester);
    await tester.dragFrom(const Offset(100, 300), const Offset(100, 0));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(onScreen(tester).single.color, PencilColor.red.color);

    await tester.tap(find.byTooltip('Stop drawing'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Draw on the score'));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(100, 500), const Offset(100, 0));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(api.written.last.map((stroke) => stroke.color), [
      PencilColor.red.color,
      PencilColor.red.color,
    ]);
    expect(
      GetIt.I<SettingsNotifier>().value.pencilColor,
      PencilColor.red,
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('without a network nothing is said, and nothing is lost', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('Draw on the score'));
    await tester.pumpAndSettle();
    api.isOffline = true;
    await draw(tester, 300);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.byType(SnackBar), findsNothing);
    final kept = await tester.runAsync(
      () => GetIt.I<SetsDatabase>().get('friday'),
    );
    expect(kept!.entries.single.strokes, hasLength(1));

    // A sync brings the set without it.
    await tester.runAsync(
      () => GetIt.I<SetsDatabase>().put(_gig.copyWith(title: 'Saturday')),
    );
    await settle(tester);
    expect(onScreen(tester), hasLength(1));

    api.isOffline = false;
    await draw(tester, 500);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(api.written.single, hasLength(2));

    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(onScreen(tester), hasLength(1), reason: 'undo outlives a save');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(api.written.last, hasLength(1));
  });

  testWidgets('leaving the page does not lose the last stroke', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Draw on the score'));
    await tester.pumpAndSettle();
    await draw(tester, 300);

    await tester.pumpWidget(const SizedBox());
    await settle(tester);

    expect(api.written.single, hasLength(1));
  });

  testWidgets('what was drawn on another device is shown', (tester) async {
    await open(tester);
    final stroke = Stroke.fromJson(const {
      'part_id': 'P1',
      'staff': 1,
      'measure': 1,
      'position': '0/1',
      'points': [
        [0, 0],
        [1, 1],
      ],
    });

    await tester.runAsync(
      () => GetIt.I<SetsDatabase>().put(
        _gig.copyWith(
          entries: [
            _gig.entries.single.copyWith(strokes: [stroke]),
          ],
        ),
      ),
    );
    await settle(tester);

    expect(onScreen(tester), [stroke]);
    await tester.pump(const Duration(seconds: 2));
    expect(api.written, isEmpty);
  });

  testWidgets('a phone has room for the pencil next to the title', (
    tester,
  ) async {
    await open(tester, size: const Size(360, 780));

    expect(find.byTooltip('Draw on the score'), findsOneWidget);
    expect(find.byTooltip('Bigger'), findsNothing);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
