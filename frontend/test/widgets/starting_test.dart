import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/theme.dart';
import 'package:score/widgets/starting.dart';

Widget _starting({Object? failure}) => Starting(
  theme: appTheme(Brightness.light),
  darkTheme: appTheme(Brightness.dark),
  failure: failure,
);

void main() {
  void openedAt(WidgetTester tester, String address) {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = address;
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
  }

  testWidgets(
    'a link straight into a score is not something to complain about',
    (tester) async {
      openedAt(tester, '/sets/def/ghi?isPerforming=true');

      await tester.pumpWidget(_starting());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    },
  );

  testWidgets('nor is a link to a set, or to any other page', (tester) async {
    for (final address in ['/sets/abc', '/settings', '/profile', '/nowhere']) {
      openedAt(tester, address);

      await tester.pumpWidget(_starting());
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('one screen, however deep the address', (tester) async {
    openedAt(tester, '/sets/def/ghi?isPerforming=true');

    await tester.pumpWidget(_starting());

    expect(find.byType(Scaffold), findsOneWidget);
  });

  testWidgets(
    'has no navigator, so the browser history is left to the router',
    (tester) async {
      openedAt(tester, '/');

      await tester.pumpWidget(_starting());

      expect(find.byType(Navigator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    },
  );

  testWidgets('an app that could not start says so instead of spinning', (
    tester,
  ) async {
    openedAt(tester, '/scores/abc');

    await tester.pumpWidget(_starting(failure: 'no database'));

    expect(find.text('The app could not start.'), findsOneWidget);
    expect(find.text('no database'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
