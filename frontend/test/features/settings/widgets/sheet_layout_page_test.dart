import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/features/settings/widgets/look_slider.dart';
import 'package:score/features/settings/widgets/sheet_layout/sheet_layout_page.dart';

import '../../../test_get_it.dart';

void main() {
  tearDown(() async {
    // It keeps the future of a load, which belongs to the clock of the test
    // that asked for it and never completes in another.
    rootBundle.clear();
    await GetIt.I.popScope();
  });

  Future<void> open(WidgetTester tester, Size screen) async {
    tester.view
      ..physicalSize = screen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => GetIt.I.registerForTesting());
    await tester.pumpWidget(const MaterialApp(home: SheetLayoutPage()));
    await tester.runAsync(
      () => rootBundle.loadString(SheetLayoutPage.sampleAsset),
    );
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  SheetLayout kept() => GetIt.I<SettingsNotifier>().value.sheetLayout;
  SheetLayout shown(WidgetTester tester) =>
      tester.widget<ScoreSheet>(find.byType(ScoreSheet)).layout;

  for (final screen in const [Size(1200, 900), Size(360, 640)]) {
    testWidgets('a slider is shown while it is dragged and kept when let go, '
        'on a screen ${screen.width} wide', (tester) async {
      await open(tester, screen);
      final slider = find.byKey(dialKey('Between notes'));

      final finger = await tester.startGesture(tester.getCenter(slider));
      await finger.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(shown(tester).noteSpacing, greaterThan(1));
      expect(kept(), const SheetLayout());

      await finger.up();
      await settle(tester);
      expect(kept().noteSpacing, greaterThan(1));
      expect(shown(tester), kept());
    });
  }

  testWidgets('a set number of measures takes the printed lines out of it, '
      'and everything can be put back', (tester) async {
    await open(tester, const Size(1200, 1400));
    bool followsPrinted() => tester.widget<Switch>(find.byType(Switch)).value;
    expect(followsPrinted(), isTrue);

    await tester.tap(find.text('What fits'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4').last);
    await settle(tester);
    expect(kept().measuresPerLine, 4);
    expect(followsPrinted(), isFalse);

    await tester.tap(find.text('Reset'));
    await settle(tester);
    expect(kept(), const SheetLayout());
    expect(followsPrinted(), isTrue);
  });
}
