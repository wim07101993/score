import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';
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

/// Picks whatever the picker is set to pick, and lets every file be read.
Future<void> _choose(WidgetTester tester, String button) async {
  await tester.tap(find.text(button));
  await _upload(tester);
}

/// The screen of a phone, which has room for a list or a score but not both.
void _onAPhone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(400, 800)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The screen of a desktop, with room for the list beside the score.
void _onADesktop(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1280, 800)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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

    expect(find.text('Choose the scores'), findsOneWidget);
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

    expect(find.text('Choose the scores'), findsNothing);
    expect(find.text('Uploading scores is for score editors.'), findsOneWidget);
  });

  testWidgets(
    'shows a file, drawn and as it will be listed, and sends nothing until '
    'it is uploaded',
    (tester) async {
      _onADesktop(tester);
      final api = TestScoresApi();
      await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
      GetIt.I.uploadForTesting(
        scores: api,
        files: [
          scoreFile(
            'autumn.musicxml',
            title: 'Autumn Leaves',
            composer: 'Joseph Kosma',
          ),
        ],
      );
      final router = await _openUploadPage(tester);

      await _choose(tester, 'Choose the scores');

      expect(api.puts, isEmpty);
      expect(find.byType(ScoreSheet), findsOneWidget);
      // In the list, over the score, and as its work title.
      expect(find.text('Autumn Leaves'), findsNWidgets(3));
      expect(find.text('Work Title'), findsOneWidget);
      expect(find.text('Composed by'), findsOneWidget);
      expect(find.text('Joseph Kosma'), findsOneWidget);
      expect(router.current.name, NewScoreRoute.name);

      await tester.tap(find.text('Upload the score'));
      await _upload(tester);

      final scoreId = api.puts.single.$1;
      expect(router.current.name, ScoreDetailRoute.name);
      expect(router.current.params.optString('scoreId'), scoreId);
    },
  );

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

    await _choose(tester, 'Choose the scores');
    expect(api.puts, isEmpty);
    await tester.tap(find.text('Upload 5 scores'));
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
    'a file that is not a score says so before anything is sent, and is not '
    'sent',
    (tester) async {
      final api = TestScoresApi();
      await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
      GetIt.I.uploadForTesting(
        scores: api,
        files: [
          scoreFile('autumn.musicxml', title: 'Autumn Leaves'),
          notAScoreFile('cover.xml'),
        ],
      );
      await _openUploadPage(tester);

      await _choose(tester, 'Choose the scores');

      expect(
        find.text('1 file, 1 is not a score and will not be uploaded'),
        findsNothing,
      );
      expect(
        find.text('2 files, 1 is not a score and will not be uploaded'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'cover.xml'),
          matching: find.text('This file is not a MusicXML score.'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(ListTile, 'cover.xml'));
      await tester.pump();
      expect(find.textContaining('It will not be uploaded.'), findsOneWidget);
      expect(api.puts, isEmpty);

      await tester.tap(find.text('Upload the score'));
      await _upload(tester);

      expect(api.puts, hasLength(1));
      expect(api.puts.single.$2, contains('Autumn Leaves'));
    },
  );

  testWidgets(
    'files can be taken out and more added, and only those left are sent',
    (tester) async {
      final api = TestScoresApi();
      await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
      GetIt.I.uploadForTesting(
        scores: api,
        files: [
          scoreFile('autumn.musicxml', title: 'Autumn Leaves'),
          scoreFile('bossa.musicxml', title: 'Blue Bossa'),
        ],
      );
      await _openUploadPage(tester);
      await _choose(tester, 'Choose the scores');

      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Blue Bossa'),
          matching: find.byTooltip('Remove from the upload'),
        ),
      );
      await tester.pump();
      GetIt.I.uploadForTesting(
        files: [scoreFile('cherokee.musicxml', title: 'Cherokee')],
      );
      await _choose(tester, 'Add scores');

      expect(find.widgetWithText(ListTile, 'Blue Bossa'), findsNothing);
      expect(find.widgetWithText(ListTile, 'Cherokee'), findsOneWidget);
      expect(api.puts, isEmpty);

      await tester.tap(find.text('Upload 2 scores'));
      await _upload(tester);

      expect(
        api.puts.map(
          (put) =>
              RegExp('<work-title>(.*)</work-title>').firstMatch(put.$2)![1],
        ),
        unorderedEquals(['Autumn Leaves', 'Cherokee']),
      );
    },
  );

  testWidgets('taking out every file is back to choosing some', (
    tester,
  ) async {
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      scores: TestScoresApi(),
      files: [scoreFile('autumn.musicxml', title: 'Autumn Leaves')],
    );
    await _openUploadPage(tester);
    await _choose(tester, 'Choose the scores');

    await tester.tap(find.byTooltip('Remove from the upload').first);
    await tester.pump();

    expect(find.text('Choose the scores'), findsOneWidget);
  });

  testWidgets('leaving with files picked and not sent asks first', (
    tester,
  ) async {
    final api = TestScoresApi();
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      scores: api,
      files: [scoreFile('autumn.musicxml', title: 'Autumn Leaves')],
    );
    final router = await _openUploadPage(tester);
    await _choose(tester, 'Choose the scores');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave without uploading?'), findsOneWidget);
    await tester.tap(find.text('Keep reviewing'));
    await tester.pumpAndSettle();
    expect(router.current.name, NewScoreRoute.name);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(router.current.name, ScoresRoute.name);
    expect(api.puts, isEmpty);
  });

  testWidgets('leaves at once when nothing is picked', (tester) async {
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(scores: TestScoresApi(), files: const []);
    final router = await _openUploadPage(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Leave without uploading?'), findsNothing);
    expect(router.current.name, ScoresRoute.name);
  });

  testWidgets(
    'a book is read one file at a time, and only the one looked at is drawn',
    (tester) async {
      _onADesktop(tester);
      final gates = <String, Completer<void>>{};
      PickedMusicXmlFile gated(String title) => PickedMusicXmlFile(
        name: '$title.musicxml',
        read: () async {
          await (gates[title] = Completer<void>()).future;
          return scoreMusicXml(title: title);
        },
      );
      await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
      GetIt.I.uploadForTesting(
        scores: TestScoresApi(),
        files: [for (var i = 1; i <= 4; i++) gated('No. $i')],
      );
      await _openUploadPage(tester);
      await _choose(tester, 'Choose the scores');

      expect(gates.keys, ['No. 1'], reason: 'the first, looked at and listed');

      gates['No. 1']!.complete();
      await _upload(tester);
      expect(gates.keys, ['No. 1', 'No. 2']);
      expect(find.byType(ScoreSheet), findsOneWidget);

      await tester.tap(find.text('No. 4.musicxml'));
      await _upload(tester);
      expect(gates.keys, ['No. 1', 'No. 2', 'No. 4']);

      for (final gate in [...gates.values]) {
        if (!gate.isCompleted) gate.complete();
      }
      await _upload(tester);
      for (final gate in [...gates.values]) {
        if (!gate.isCompleted) gate.complete();
      }
      await _upload(tester);

      expect(find.byType(ScoreSheet), findsOneWidget);
      expect(find.text('No. 4'), findsNWidgets(3));
    },
  );

  testWidgets(
    'on a phone the files are a list, each opened as a page of its own',
    (tester) async {
      _onAPhone(tester);
      final api = TestScoresApi();
      await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
      GetIt.I.uploadForTesting(
        scores: api,
        files: [
          scoreFile('autumn.musicxml', title: 'Autumn Leaves'),
          scoreFile('bossa.musicxml', title: 'Blue Bossa'),
          scoreFile('cherokee.musicxml', title: 'Cherokee'),
        ],
      );
      await _openUploadPage(tester);
      await _choose(tester, 'Choose the scores');

      expect(find.byType(ScoreSheet), findsNothing);
      await tester.tap(find.text('Blue Bossa'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 3'), findsOneWidget);
      expect(find.byType(ScoreSheet), findsOneWidget);

      await tester.tap(find.byTooltip('The file after'));
      await _upload(tester);
      expect(find.text('3 of 3'), findsOneWidget);
      expect(find.text('cherokee.musicxml'), findsOneWidget);

      await tester.tap(find.byTooltip('Remove from the upload'));
      await _upload(tester);
      expect(find.text('2 of 2'), findsOneWidget);
      expect(find.text('bossa.musicxml'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Leave without uploading?'), findsNothing);
      expect(find.widgetWithText(ListTile, 'Cherokee'), findsNothing);

      await tester.tap(find.text('Upload 2 scores'));
      await _upload(tester);
      expect(api.puts, hasLength(2));
    },
  );

  testWidgets('on a phone a single file is shown straight away', (
    tester,
  ) async {
    _onAPhone(tester);
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      scores: TestScoresApi(),
      files: [scoreFile('autumn.musicxml', title: 'Autumn Leaves')],
    );
    await _openUploadPage(tester);
    await _choose(tester, 'Choose the scores');

    expect(find.byType(ScoreSheet), findsOneWidget);
    expect(find.text('Upload the score'), findsOneWidget);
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
          scoreFile('cherokee.musicxml', title: 'Cherokee'),
        ],
      );
      final router = await _openUploadPage(tester);

      await _choose(tester, 'Choose the scores');
      await tester.tap(find.text('Upload 3 scores'));
      await _upload(tester);

      expect(find.text('2 of 3 uploaded, 1 failed'), findsOneWidget);
      expect(find.text('500: the disk is full'), findsOneWidget);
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

      expect(find.text('3 of 3 uploaded'), findsOneWidget);
      final bossa = api.puts
          .where((put) => put.$2.contains('Blue Bossa'))
          .map((put) => put.$1);
      expect(bossa, hasLength(2));
      expect(bossa.toSet(), hasLength(1), reason: 'sent again as one score');
      expect(router.current.name, ScoresRoute.name);
    },
  );

  testWidgets('leaving while files are on their way asks first', (
    tester,
  ) async {
    final api = TestScoresApi()..gate = Completer<void>();
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      scores: api,
      files: [
        scoreFile('autumn.musicxml', title: 'Autumn Leaves'),
        scoreFile('bossa.musicxml', title: 'Blue Bossa'),
      ],
    );
    await _openUploadPage(tester);
    await _choose(tester, 'Choose the scores');
    await tester.tap(find.text('Upload 2 scores'));
    await _upload(tester);

    await tester.binding.handlePopRoute();
    await _upload(tester);
    expect(find.text('Stop uploading?'), findsOneWidget);
    await tester.tap(find.text('Keep uploading'));
    await _upload(tester);
    expect(find.text('Uploading…'), findsNWidgets(2));

    api.gate!.complete();
    await _upload(tester);
  });
}
