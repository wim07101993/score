import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/widgets/keep_screen_on.dart';

import 'test_screen.dart';

void main() {
  testWidgets('the screen is kept on while it is wanted', (tester) async {
    final screen = TestScreen()..install();

    await tester.pumpWidget(_page(isWanted: false));
    expect(screen.toggles, isEmpty);

    await tester.pumpWidget(_page(isWanted: true));
    await tester.pump();
    expect(screen.toggles, [true]);

    await tester.pumpWidget(_page(isWanted: false));
    await tester.pump();
    expect(screen.toggles, [true, false]);
  });

  testWidgets('the screen may go dark once the page is gone', (tester) async {
    final screen = TestScreen()..install();

    await tester.pumpWidget(_page(isWanted: true));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(screen.toggles, [true, false]);
  });

  testWidgets('one page that is done leaves it on for the other', (
    tester,
  ) async {
    final screen = TestScreen()..install();
    Widget pages({required bool first}) => Column(
      children: [
        _page(isWanted: first),
        _page(isWanted: true),
      ],
    );

    await tester.pumpWidget(pages(first: true));
    await tester.pumpWidget(pages(first: false));
    await tester.pump();

    expect(screen.toggles, [true]);
  });

  testWidgets('a page that is covered does not keep it on', (tester) async {
    final screen = TestScreen()..install();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: _page(isWanted: true)),
    );

    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold()),
    );
    await tester.pumpAndSettle();
    expect(screen.toggles, [true, false]);

    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(screen.toggles, [true, false, true]);
  });

  testWidgets(
    'a screen that refuses does not break the page, nor the next try',
    (
      tester,
    ) async {
      final screen = TestScreen()
        ..refuses = true
        ..install();

      await tester.pumpWidget(_page(isWanted: true));
      await tester.pump();
      screen.refuses = false;
      await tester.pumpWidget(_page(isWanted: false));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(screen.toggles, [false]);
    },
  );
}

Widget _page({required bool isWanted}) =>
    KeepScreenOn(isWanted: isWanted, child: const SizedBox());
