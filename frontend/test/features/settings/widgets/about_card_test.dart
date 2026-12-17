import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:score/features/app_update/behaviours/get_newest_release.dart';
import 'package:score/features/settings/widgets/about_card.dart';

Future<void> _show(
  WidgetTester tester, {
  required String version,
  required Future<http.Response> Function() github,
}) async {
  PackageInfo.setMockInitialValues(
    appName: 'score',
    packageName: 'app.wvl.score',
    version: version,
    buildNumber: '0',
    buildSignature: '',
  );
  GetIt.I.registerFactory(
    () => GetNewestRelease(
      monitor: null,
      httpClient: MockClient((_) => github()),
    ),
  );
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: AboutCard())),
    ),
  );
  await tester.pumpAndSettle();
}

Future<http.Response> Function() _newest(String tag) =>
    () async => http.Response(jsonEncode({'tag_name': tag}), 200);

void main() {
  tearDown(() => GetIt.I.reset());

  testWidgets('shows the version of this build', (tester) async {
    await _show(tester, version: '0.11.0', github: _newest('v0.11.0'));

    expect(find.text('0.11.0'), findsOneWidget);
    expect(find.text('Asks GitHub, where the app is released.'), findsOne);
  });

  testWidgets('says when a newer version is out', (tester) async {
    await _show(tester, version: '0.10.2', github: _newest('v0.11.0'));

    await tester.tap(find.text('Check for a newer version'));
    await tester.pumpAndSettle();

    expect(find.text('Version 0.11.0 is out.'), findsOneWidget);
  });

  testWidgets('says when this is the newest version', (tester) async {
    await _show(tester, version: '0.11.0', github: _newest('v0.11.0'));

    await tester.tap(find.text('Check for a newer version'));
    await tester.pumpAndSettle();

    expect(find.text('This is the newest version.'), findsOneWidget);
  });

  testWidgets('says when this build is ahead of every release', (
    tester,
  ) async {
    await _show(tester, version: '2.0.0', github: _newest('v0.11.0'));

    await tester.tap(find.text('Check for a newer version'));
    await tester.pumpAndSettle();

    expect(
      find.text('This build is newer than the newest release, 0.11.0.'),
      findsOneWidget,
    );
  });

  testWidgets('says when GitHub could not be asked', (tester) async {
    await _show(
      tester,
      version: '0.11.0',
      github: () async => http.Response('rate limited', 403),
    );

    await tester.tap(find.text('Check for a newer version'));
    await tester.pumpAndSettle();

    expect(
      find.text('GitHub could not be asked. Try again in a while.'),
      findsOneWidget,
    );
  });

  testWidgets('opens the licenses', (tester) async {
    await _show(tester, version: '0.11.0', github: _newest('v0.11.0'));

    await tester.tap(find.text('Licenses'));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
  });
}
