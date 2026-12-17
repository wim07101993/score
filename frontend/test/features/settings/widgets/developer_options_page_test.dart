import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/config.dart';
import 'package:score/features/auth/widgets/refresh_token_button.dart';
import 'package:score/features/settings/widgets/developer_options_page.dart';

import '../../../test_get_it.dart';

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets('shows the settings this app was deployed with', (tester) async {
    await tester.runAsync(() => GetIt.I.registerForTesting());

    await tester.pumpWidget(const MaterialApp(home: DeveloperOptionsPage()));
    await tester.runAsync(() => rootBundle.loadString(Config.deployedAsset));
    await tester.pump();
    await tester.pump();

    expect(find.text('Deployment settings'), findsOneWidget);
    expect(find.text(Config.deployedAsset), findsOneWidget);
    expect(find.text('Platform'), findsOneWidget);
    expect(find.text('Build'), findsOneWidget);
    expect(
      find.textContaining('"baseUrl"', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('has the technical details of signing in', (tester) async {
    await tester.runAsync(
      () => GetIt.I.registerForTesting(
        user: const {'sub': 'player'},
        userInfo: const {'sub': 'player', 'name': 'Ada Player'},
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: DeveloperOptionsPage()));
    // Not pumpAndSettle: the checks whether the API and the provider can be
    // reached keep spinning while they wait.
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('User info'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(RefreshTokenButton), findsOneWidget);
    expect(find.text('Client id'), findsOneWidget);
    expect(find.text('player'), findsOneWidget);
    expect(
      find.textContaining('Ada Player', findRichText: true),
      findsOneWidget,
    );
  });
}
