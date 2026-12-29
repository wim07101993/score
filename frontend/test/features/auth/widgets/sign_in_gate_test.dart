import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oidc/oidc.dart';
import 'package:score/features/auth/widgets/sign_in_button.dart';
import 'package:score/features/auth/widgets/sign_in_gate.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/router.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';
import '../../../test_oidc.dart';

Map<String, Object?> _viewer(String id) => {
  'sub': id,
  'roles': {'score_viewer': <String, dynamic>{}},
};

/// A server with one set, for whoever is signed in.
class _Api() extends SetsApi {
  this : super(clientFactory: testClientFactory());

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<SyncChanges<ScoreSet>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (
    changed: [
      ScoreSet(
        id: 'wedding',
        title: 'The Wedding',
        description: '',
        entries: const [],
        sharedWith: const [],
        isOwner: false,
        lastChangedAt: DateTime.utc(2026),
      ),
    ],
    deleted: <DeletedEntity>[],
  );
}

void main() {
  tearDown(() => GetIt.I.popScope());

  TestOidcUserManager manager() =>
      GetIt.I<OidcUserManager>() as TestOidcUserManager;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 2)),
      );
    }
    await tester.pump();
  }

  Future<void> changeTo(WidgetTester tester, String? id) async {
    await tester.runAsync(
      () async => manager().changeTo(
        id == null ? null : await testOidcUser(claims: _viewer(id)),
      ),
    );
    await settle(tester);
  }

  for (final address in [
    '/scores/misty',
    '/scores/new',
    '/sets',
    '/sets/wedding',
    '/sets/wedding/opener',
    '/collections',
    '/collections/upload',
    '/collections/classics',
    '/collections/classics/misty',
  ]) {
    testWidgets('a link to $address asks to sign in', (tester) async {
      await tester.runAsync(() => GetIt.I.registerForTesting());
      final router = AppRouter();
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router.config(
            deepLinkBuilder: (_) => router.deepLinkTo(address),
          ),
        ),
      );
      await settle(tester);

      expect(find.byType(SignInButton), findsOneWidget);
      expect(find.textContaining('Sign in to'), findsOneWidget);
      expect(find.textContaining('could not be found'), findsNothing);
      expect(find.textContaining('score viewers'), findsNothing);
      expect(find.textContaining('score editors'), findsNothing);
    });
  }

  testWidgets('opens what the link leads to once signed in', (tester) async {
    await tester.runAsync(() async {
      await GetIt.I.registerForTesting();
      GetIt.I
        ..unregister<SetsApi>()
        ..registerSingleton<SetsApi>(_Api());
      manager().signsInAs = await testOidcUser(claims: _viewer('player'));
    });
    final router = AppRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          deepLinkBuilder: (_) => DeepLink([SetDetailRoute(setId: 'wedding')]),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.byType(SignInButton));
    await settle(tester);

    expect(manager().signIns, 1);
    expect(find.byType(SignInButton), findsNothing);
    expect(find.text('The Wedding'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('keeps what was typed for the one who typed it', (tester) async {
    await tester.runAsync(
      () => GetIt.I.registerForTesting(user: _viewer('player')),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: SignInGate(
          prompt: 'Sign in to type.',
          child: Scaffold(body: TextField()),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'half a title');

    await changeTo(tester, null);
    expect(find.text('Sign in to type.'), findsOneWidget);
    expect(find.text('half a title'), findsNothing);

    await changeTo(tester, 'player');
    expect(find.text('half a title'), findsOneWidget);

    await changeTo(tester, null);
    await changeTo(tester, 'somebody else');
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('half a title'), findsNothing);
  });
}
