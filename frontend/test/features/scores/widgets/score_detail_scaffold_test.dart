import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/side_bar_button.dart';
import 'package:score/features/scores/widgets/score_detail/download_score_button.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

import '../../../test_get_it.dart';

const _viewer = {
  'sub': 'player',
  'roles': {'score_viewer': <String, dynamic>{}},
};

ScoreWithMusicxml _beethoven() {
  final musicxml = File(
    '../test/example_data/BeetAnGeSample.musicxml',
  ).readAsStringSync();
  return ScoreWithMusicxml(
    metadata: Score(id: 'beethoven', lastChangedAt: DateTime.utc(2026)),
    musicxml: musicxml,
    score: parseMusicXml(musicxml),
  );
}

Widget _scaffold({
  required ScoreWithMusicxml score,
  required ScoreViewSettings settings,
  required Future<void> Function(ScoreViewSettings) save,
}) => MaterialApp(
  home: ScoreDetailsScaffold(
    isLoading: false,
    score: score,
    scoreViewSettings: settings,
    saveViewSettings: save,
    isPerforming: false,
    onPerformingChanged: (_) {},
  ),
);

void main() {
  tearDown(() => GetIt.I.popScope());

  Future<List<ScoreViewSettings>> opened(
    WidgetTester tester, {
    ScoreViewSettings settings = const ScoreViewSettings.defaultView(),
  }) async {
    tester.view
      ..physicalSize = const Size(1200, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _viewer));
    final saved = <ScoreViewSettings>[];
    await tester.pumpWidget(
      _scaffold(
        score: _beethoven(),
        settings: settings,
        save: (settings) async => saved.add(settings),
      ),
    );
    await tester.pump();
    return saved;
  }

  testWidgets('keeps how it is read once the reader stops changing it', (
    tester,
  ) async {
    final saved = await opened(tester);

    await tester.tap(find.byTooltip('A semitone higher'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('A semitone higher'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(saved, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    expect(saved.map((settings) => settings.transposition), [2]);
  });

  testWidgets('says where a capo goes once it is transposed', (tester) async {
    await opened(tester);
    expect(find.textContaining('capo'), findsNothing);

    await tester.tap(find.byTooltip('A semitone higher'));
    await tester.pump();
    expect(find.text('capo 1'), findsOneWidget);

    await tester.tap(find.byTooltip('A semitone lower'));
    await tester.pump();
    expect(find.textContaining('capo'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('does not keep what it was opened with', (tester) async {
    final saved = await opened(
      tester,
      settings: ScoreViewSettings(
        transposition: 3,
        hiddenParts: [],
        zoom: 1,
      ),
    );

    await tester.pump(const Duration(seconds: 1));
    expect(saved, isEmpty);
  });

  testWidgets('keeps a change that is still waiting when it is closed', (
    tester,
  ) async {
    final saved = await opened(tester);

    await tester.tap(find.byTooltip('A semitone higher'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());

    expect(saved.map((settings) => settings.transposition), [1]);
  });

  testWidgets('keeps the size a pinch lets go at, once it has let go', (
    tester,
  ) async {
    final saved = await opened(tester);
    final between = tester.getCenter(find.byType(ScoreSheet));

    final first = await tester.startGesture(
      between - const Offset(0, 50),
      pointer: 1,
    );
    final second = await tester.startGesture(
      between + const Offset(0, 50),
      pointer: 2,
    );
    await tester.pump();
    for (var step = 0; step < 10; step++) {
      await first.moveBy(const Offset(0, -5));
      await second.moveBy(const Offset(0, 5));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(saved, isEmpty, reason: 'nothing is kept while the fingers move');

    await first.up();
    await second.up();
    await tester.pump();
    expect(saved, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    expect(saved.map((settings) => settings.zoom), [closeTo(2, 0.001)]);
  });

  testWidgets('turning a tablet keeps the music that was at the top', (
    tester,
  ) async {
    await opened(tester);
    tester.view.physicalSize = const Size(800, 1280);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SideBarButton));
    await tester.pumpAndSettle();
    ScrollPosition scroll() => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(ScoreSheet),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    List<int> measuresAtTheTop() {
      final canvas = find.byType(ScoreCanvas);
      final sheet = tester.widget<ScoreSheet>(find.byType(ScoreSheet));
      final y =
          (tester.getRect(find.byType(ScoreSheet)).top -
              tester.getRect(canvas).top) /
          sheet.controller.staffSpace;
      return tester
          .widget<ScoreCanvas>(canvas)
          .layout
          .systems
          .firstWhere((line) => line.top + line.height > y)
          .measures
          .map((slot) => slot.index)
          .toList();
    }

    scroll().jumpTo(700);
    await tester.pump();
    final reading = measuresAtTheTop().first;
    expect(reading, greaterThan(0));

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(measuresAtTheTop(), contains(reading));

    tester.view.physicalSize = const Size(800, 1280);
    await tester.pumpAndSettle();
    expect(scroll().pixels, closeTo(700, 0.5));
  });

  testWidgets('the end of the side panel clears the bar of the system', (
    tester,
  ) async {
    await opened(tester);
    tester.view
      ..physicalSize = const Size(360, 480)
      ..padding = const FakeViewPadding(bottom: 48);
    await tester.pumpAndSettle();
    final button = find.byType(DownloadScoreButton);
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find
          .ancestor(of: button, matching: find.byType(Scrollable))
          .first,
    );
    final panel = tester
        .state<ScrollableState>(
          find.ancestor(of: button, matching: find.byType(Scrollable)).first,
        )
        .position;
    panel.jumpTo(panel.maxScrollExtent);
    await tester.pump();

    expect(panel.maxScrollExtent, greaterThan(0));
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(480 - 48));
  });

  testWidgets('offers the score as a PDF and as an image', (tester) async {
    await opened(tester);
    final button = find.byType(DownloadScoreButton);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('PDF, as on screen (.pdf)'), findsOneWidget);
    expect(find.text('Image, as on screen (.png)'), findsOneWidget);
  });
}
