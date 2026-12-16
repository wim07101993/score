import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/router.dart';

import '../../../test_get_it.dart';
import '../../../test_uploads.dart';

const _editor = {
  'sub': 'librarian',
  'roles': {
    'score_editor': <String, dynamic>{},
    'score_viewer': <String, dynamic>{},
  },
};

Future<AppRouter> _openUploadPage(WidgetTester tester) async {
  final router = AppRouter();
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router.config(
        deepLinkBuilder: (_) =>
            const DeepLink([ScoresRoute(), NewScoreRoute()]),
      ),
    ),
  );
  await tester.pump();
  return router;
}

/// Lets the uploads, and the in-memory stores they write to, run to the end.
Future<void> _upload(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets('an editor who may not read scores can still upload one', (
    tester,
  ) async {
    await tester.runAsync(
      () => GetIt.I.registerForTesting(
        user: const {
          'sub': 'librarian',
          'roles': {'score_editor': <String, dynamic>{}},
        },
      ),
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: AppRouter().config(
          deepLinkBuilder: (_) => const DeepLink([NewScoreRoute()]),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Upload score(s)'), findsOneWidget);
    expect(find.text('Scores are for score viewers.'), findsNothing);
  });

  testWidgets('somebody who is not an editor is told uploading is not theirs', (
    tester,
  ) async {
    await tester.runAsync(
      () => GetIt.I.registerForTesting(
        user: const {
          'sub': 'player',
          'roles': {'score_viewer': <String, dynamic>{}},
        },
      ),
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: AppRouter().config(
          deepLinkBuilder: (_) => const DeepLink([NewScoreRoute()]),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Upload score(s)'), findsNothing);
    expect(find.text('Uploading scores is for score editors.'), findsOneWidget);
  });

  testWidgets('one file is opened once it is uploaded, as it always was', (
    tester,
  ) async {
    final api = TestScoresApi();
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      scores: api,
      files: [scoreFile('autumn.musicxml', title: 'Autumn Leaves')],
    );
    final router = await _openUploadPage(tester);

    await tester.tap(find.text('Upload score(s)'));
    await _upload(tester);

    final scoreId = api.puts.single.$1;
    expect(router.current.name, ScoreDetailRoute.name);
    expect(router.current.params.optString('scoreId'), scoreId);
  });

  testWidgets('a book shows how far each file is, a few at a time', (
    tester,
  ) async {
    final api = TestScoresApi()..gate = Completer<void>();
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      scores: api,
      files: [
        for (var i = 1; i <= 5; i++) scoreFile('$i.musicxml', title: 'No. $i'),
      ],
    );
    final router = await _openUploadPage(tester);

    await tester.tap(find.text('Upload score(s)'));
    await _upload(tester);

    expect(find.text('0 of 5 uploaded'), findsOneWidget);
    expect(find.text('Uploading…'), findsNWidgets(3));
    expect(find.text('Waiting'), findsNWidgets(2));

    api.gate!.complete();
    await _upload(tester);

    expect(api.puts, hasLength(5));
    expect(router.current.name, ScoresRoute.name);
    expect(find.text('All 5 scores are uploaded.'), findsOneWidget);
  });

  testWidgets(
    'a book goes on past the files that fail, which say why and can be sent '
    'again',
    (tester) async {
      final api = TestScoresApi()..refused.add('Blue Bossa');
      await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
      GetIt.I.uploadForTesting(
        scores: api,
        files: [
          scoreFile('autumn.musicxml', title: 'Autumn Leaves'),
          scoreFile('bossa.musicxml', title: 'Blue Bossa'),
          notAScoreFile('cover.xml'),
          scoreFile('cherokee.musicxml', title: 'Cherokee'),
        ],
      );
      final router = await _openUploadPage(tester);

      await tester.tap(find.text('Upload score(s)'));
      await _upload(tester);

      expect(find.text('2 of 4 uploaded, 2 failed'), findsOneWidget);
      expect(find.text('500: the disk is full'), findsOneWidget);
      expect(find.text('This file is not a MusicXML score.'), findsOneWidget);
      expect(router.current.name, NewScoreRoute.name);
      final stored = await tester.runAsync(
        () => GetIt.I<ScoresDatabase>().getAll(),
      );
      expect(
        stored!.map((score) => score.work?.title),
        unorderedEquals(['Autumn Leaves', 'Cherokee']),
      );

      api.refused.clear();
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, 'bossa.musicxml'),
          matching: find.byTooltip('Try again'),
        ),
      );
      await _upload(tester);

      expect(find.text('3 of 4 uploaded, 1 failed'), findsOneWidget);
      final bossa = api.puts
          .where((put) => put.$2.contains('Blue Bossa'))
          .map((put) => put.$1);
      expect(bossa, hasLength(2));
      expect(bossa.toSet(), hasLength(1), reason: 'sent again as one score');

      await tester.tap(find.text('Go to the scores'));
      await tester.pumpAndSettle();
      expect(router.current.name, ScoresRoute.name);
    },
  );
}
