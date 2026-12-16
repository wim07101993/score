import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/scores/models/creators.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/widgets/score_detail/upload_score_button.dart';

import '../../../test_get_it.dart';
import '../../../test_uploads.dart';

const _editor = {
  'sub': 'librarian',
  'roles': {
    'score_editor': <String, dynamic>{},
    'score_viewer': <String, dynamic>{},
  },
};

final _current = Score(
  id: 'autumn',
  lastChangedAt: DateTime.utc(2026),
  work: const Work(title: 'Autumn Leaves'),
  creators: const Creators(composers: ['Joseph Kosma']),
);

Future<void> _pump(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

Future<void> _openReplacement(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: UploadScoreButton(score: _current)),
    ),
  );
  await tester.tap(find.text('Replace this score'));
  await _pump(tester);
}

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets(
    'shows the new file, and what it changes, before it replaces anything',
    (tester) async {
      final api = TestScoresApi();
      await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
      GetIt.I.uploadForTesting(
        files: const [],
        scores: api,
        replacement: scoreMusicXml(title: 'Les feuilles mortes'),
      );

      await _openReplacement(tester);

      expect(find.text('Replace “Autumn Leaves”'), findsOneWidget);
      expect(find.byType(ScoreSheet), findsOneWidget);
      expect(find.text('Listed as “Autumn Leaves” until now'), findsOneWidget);
      expect(find.text('Was Joseph Kosma'), findsOneWidget);
      expect(api.puts, isEmpty);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(ScoreSheet), findsNothing);
      expect(api.puts, isEmpty);

      await tester.tap(find.text('Replace this score'));
      await _pump(tester);
      await tester.tap(find.text('Replace'));
      await _pump(tester);

      expect(api.puts.single.$1, 'autumn', reason: 'the same score, again');
      expect(api.puts.single.$2, contains('Les feuilles mortes'));
    },
  );

  testWidgets('a file that is not a score cannot replace one', (tester) async {
    final api = TestScoresApi();
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _editor));
    GetIt.I.uploadForTesting(
      files: const [],
      scores: api,
      replacement: '<html></html>',
    );

    await _openReplacement(tester);

    expect(
      find.text(
        'This file is not a MusicXML score, so it cannot replace this one.',
      ),
      findsOneWidget,
    );
    expect(find.text('Replace'), findsNothing);
    expect(api.puts, isEmpty);
  });
}
