import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/links/models.dart';
import 'package:score/features/links/storage/links_api.dart';
import 'package:score/features/links/widgets/share_score_button.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';

const _viewer = {
  'sub': 'player',
  'roles': {'score_viewer': <String, dynamic>{}},
};

/// The server as far as making a link goes: it makes one, or cannot be
/// reached.
class _Api() extends LinksApi {
  this : super(clientFactory: testClientFactory());

  bool reachable = true;

  final List<({String scoreId, int days})> made = [];

  @override
  Future<bool> canBeReached() async => reachable;

  @override
  Future<Link> createLink(String scoreId, {required int days}) async {
    made.add((scoreId: scoreId, days: days));
    return Link(
      id: 'c0c0c0c0-0000-4000-8000-000000000001',
      expiresAt: DateTime(2026, 12, 28, 21, 14),
    );
  }
}

void main() {
  late _Api api;

  tearDown(() => GetIt.I.popScope());

  Future<void> showButton(WidgetTester tester) async {
    api = _Api();
    await tester.runAsync(() => GetIt.I.registerForTesting(user: _viewer));
    GetIt.I
      ..unregister<LinksApi>()
      ..registerSingleton<LinksApi>(api);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ShareScoreButton(
              score: Score(
                id: 'beethoven',
                lastChangedAt: DateTime.utc(2026),
                work: const Work(title: 'Sample'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> shareFor(WidgetTester tester, String howLong) async {
    await tester.tap(find.text('Share a link'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('That works for $howLong'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  testWidgets('offers a day, a week and 30 days', (tester) async {
    await showButton(tester);

    await tester.tap(find.text('Share a link'));
    await tester.pumpAndSettle();

    expect(find.text('That works for a day'), findsOneWidget);
    expect(find.text('That works for a week'), findsOneWidget);
    expect(find.text('That works for 30 days'), findsOneWidget);
    expect(api.made, isEmpty, reason: 'nothing is made before it is chosen');
  });

  testWidgets('makes a link as soon as how long is chosen, and shows where '
      'it is opened and until when', (tester) async {
    await showButton(tester);

    await shareFor(tester, 'a week');

    expect(api.made, [(scoreId: 'beethoven', days: 7)]);
    expect(find.text('A link to this score'), findsOneWidget);
    // The web app of the test config: where its sign-in comes back to.
    expect(
      find.text(
        'http://localhost:3000/links/c0c0c0c0-0000-4000-8000-000000000001',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('until Monday, December 28, 2026 at 9:14 PM'),
      findsOneWidget,
    );
  });

  testWidgets('copies the link when asked to', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await showButton(tester);
    await shareFor(tester, 'a day');

    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();

    expect(
      copied,
      'http://localhost:3000/links/c0c0c0c0-0000-4000-8000-000000000001',
    );
    expect(find.text('Copied'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('A link to this score'), findsNothing);
  });

  testWidgets('says so when a link could not be made', (tester) async {
    await showButton(tester);
    api.reachable = false;

    await shareFor(tester, '30 days');

    expect(api.made, isEmpty);
    expect(find.text('A link to this score'), findsNothing);
    expect(
      find.textContaining('A link could not be made: The server cannot be'),
      findsOneWidget,
    );
  });
}
