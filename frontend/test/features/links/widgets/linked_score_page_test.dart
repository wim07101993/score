import 'dart:io';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/links/models.dart';
import 'package:score/features/links/storage/links_api.dart';
import 'package:score/features/links/widgets/link_notice.dart';
import 'package:score/features/scores/models/creators.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_in_button.dart';
import 'package:score/router.dart';
import 'package:score/storage/api_exception.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';

const _editor = {
  'sub': 'librarian',
  'roles': {
    'score_viewer': <String, dynamic>{},
    'score_editor': <String, dynamic>{},
  },
};

/// The server as far as opening a link goes: the one link it still knows, or
/// none, or no server at all.
class _Api() extends LinksApi {
  this : super(clientFactory: testClientFactory());

  bool reachable = true;

  bool linkWorks = true;

  int asked = 0;

  /// What the server answers instead of the link, when it fails.
  ApiException? failure;

  @override
  Future<bool> canBeReached() async => reachable;

  @override
  Future<({Link link, Score score})?> getLink(String linkId) async {
    asked++;
    if (failure case final failure?) {
      throw failure;
    }
    if (!linkWorks || linkId != 'handed-over') {
      return null;
    }
    return (
      link: Link(id: linkId, expiresAt: DateTime(2026, 12, 28, 21, 14)),
      score: Score(
        id: 'beethoven',
        lastChangedAt: DateTime.utc(2026),
        work: const Work(title: 'An die ferne Geliebte'),
        creators: const Creators(composers: ['Ludwig van Beethoven']),
      ),
    );
  }

  @override
  Future<String?> getLinkMusicXml(String linkId) async =>
      linkWorks && linkId == 'handed-over'
      ? File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync()
      : null;
}

void main() {
  late _Api api;
  late AppRouter router;

  tearDown(() => GetIt.I.popScope());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pump();
  }

  /// The page a link leads to, opened the way the address of a link opens it:
  /// with nothing behind it. Nobody is signed in unless [user] says who.
  Future<void> openLink(
    WidgetTester tester,
    String linkId, {
    Map<String, Object?>? user,
    bool? isPerforming,
    void Function(_Api api)? server,
  }) async {
    tester.view
      ..physicalSize = const Size(1200, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _Api();
    server?.call(api);
    await tester.runAsync(() => GetIt.I.registerForTesting(user: user));
    GetIt.I
      ..unregister<LinksApi>()
      ..registerSingleton<LinksApi>(api);
    router = AppRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          deepLinkBuilder: (_) => DeepLink(
            router.stackAt(
              router.pathOf(
                LinkedScoreRoute(linkId: linkId, isPerforming: isPerforming),
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('opens the score for somebody who is not signed in', (
    tester,
  ) async {
    await openLink(tester, 'handed-over');

    expect(find.text('An die ferne Geliebte'), findsWidgets);
    expect(find.text('Ludwig van Beethoven'), findsOneWidget);
    expect(find.byType(ZoomInButton), findsOneWidget);
    expect(find.text('Perform'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
    expect(
      find.text(
        'You are reading this score through a link. It works until '
        'Monday, December 28, 2026 at 9:14 PM.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('has nothing of the library around it', (tester) async {
    await openLink(tester, 'handed-over');

    expect(router.stack, hasLength(1));
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('Share a link'), findsNothing);
    expect(find.text('Change the details'), findsNothing);
    expect(find.text('Replace this score'), findsNothing);
    expect(find.text('Delete this score'), findsNothing);
  });

  testWidgets('keeps nothing of the score on this device', (tester) async {
    await openLink(tester, 'handed-over');

    final kept = await tester.runAsync(
      () => GetIt.I<ScoresDatabase>().get('beethoven'),
    );
    expect(kept, isNull);
  });

  // Whoever made a link opens it to see what they are handing out, and they
  // are signed in. What they see is what whoever they hand it to will.
  testWidgets('is the same page for somebody who could change the score', (
    tester,
  ) async {
    await openLink(tester, 'handed-over', user: _editor);

    expect(find.text('An die ferne Geliebte'), findsWidgets);
    expect(find.byType(LinkNotice), findsOneWidget);
    expect(find.text('Share a link'), findsNothing);
    expect(find.text('Change the details'), findsNothing);
    expect(find.text('Replace this score'), findsNothing);
    expect(find.text('Delete this score'), findsNothing);
  });

  testWidgets('is played on the stand, and back', (tester) async {
    await openLink(tester, 'handed-over');

    await tester.tap(find.text('Perform'));
    await tester.pumpAndSettle();

    expect(router.currentUrl, '/links/handed-over?isPerforming=true');
    expect(find.byType(LinkNotice), findsNothing);
    expect(find.byType(ZoomInButton), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(router.currentUrl, '/links/handed-over');
    expect(find.byType(LinkNotice), findsOneWidget);
  });

  testWidgets('says so when the link opens nothing', (tester) async {
    await openLink(
      tester,
      'handed-over',
      server: (api) => api.linkWorks = false,
    );

    expect(find.byType(ZoomInButton), findsNothing);
    expect(find.textContaining('This link does not open a score.'), findsOne);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('says why when it could not be opened, and tries again', (
    tester,
  ) async {
    await openLink(
      tester,
      'handed-over',
      server: (api) => api.reachable = false,
    );

    expect(find.text('This link could not be opened.'), findsOneWidget);
    expect(find.textContaining('cannot be reached right now'), findsOneWidget);
    expect(
      find.textContaining('This link does not open a score.'),
      findsNothing,
    );
    expect(api.asked, 0);

    api.reachable = true;
    await tester.tap(find.text('Try again'));
    await settle(tester);

    expect(find.text('This link could not be opened.'), findsNothing);
    expect(find.text('An die ferne Geliebte'), findsWidgets);
    expect(find.byType(ZoomInButton), findsOneWidget);
  });

  testWidgets('says what the server said when it failed', (tester) async {
    await openLink(
      tester,
      'handed-over',
      server: (api) => api.failure = ApiException.fromProblemDetails(
        problem: testProblem(
          ErrorCode.internalError,
          status: 500,
          detail: 'failed to get the score a link opens',
        ),
      ),
    );

    expect(find.byType(ZoomInButton), findsNothing);
    expect(find.text('This link could not be opened.'), findsOneWidget);
    expect(
      find.text('500: failed to get the score a link opens'),
      findsOneWidget,
    );
    expect(
      find.textContaining('This link does not open a score.'),
      findsNothing,
    );
  });
}
