import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

const _screen = Size(800, 1200);
const _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 8);

/// A sheet as the app opens one, within the zoom the stored view allows, on a
/// tablet-sized screen with the touch slop Android hands the app: less than
/// half the one the web and a desktop get, and what let the scroll win the
/// race for a pinch.
Future<SheetController> _openedSheet(WidgetTester tester) async {
  tester.view
    ..physicalSize = _screen
    ..devicePixelRatio = 1
    ..gestureSettings = const ui.GestureSettings(physicalTouchSlop: 8);
  addTearDown(tester.view.reset);
  final controller = SheetController(
    score: parseMusicXml(
      File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
    ),
    minZoom: ScoreViewSettings.minZoom,
    maxZoom: ScoreViewSettings.maxZoom,
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: ScoreSheet(controller: controller),
    ),
  );
  await tester.pump();
  return controller;
}

ScrollPosition _scroll(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable)).position;

/// How the sheet is magnified right now.
Matrix4 _magnification(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.byType(ScoreSheet),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform;

/// The point of the sheet as it is drawn that is on screen at [screen].
Offset _sheetAt(WidgetTester tester, Offset screen) =>
    MatrixUtils.transformPoint(
      Matrix4.inverted(_magnification(tester)),
      screen,
    );

/// The line of music on screen at [screen], and the measure at that point in
/// it, by the measure's index.
({List<int> line, int measure}) _musicAt(
  WidgetTester tester,
  SheetController controller,
  Offset screen,
) {
  final layout = controller.layoutFor(_screen.width - _padding.horizontal);
  final x = (screen.dx - _padding.left) / controller.staffSpace;
  final y =
      (screen.dy + _scroll(tester).pixels - _padding.top) /
      controller.staffSpace;
  final line = layout.systems.lastWhere((system) => system.top <= y);
  return (
    line: [for (final slot in line.measures) slot.index],
    measure: line.measureAtX(x)!.index,
  );
}

/// Two fingers down at [a] and [b], moved by [aBy] and [bBy] over [steps]
/// frames, and left down.
Future<(TestGesture, TestGesture)> _pinch(
  WidgetTester tester, {
  required Offset a,
  required Offset b,
  Offset aBy = Offset.zero,
  Offset bBy = Offset.zero,
  int steps = 20,
}) async {
  final first = await tester.startGesture(a, pointer: 1);
  final second = await tester.startGesture(b, pointer: 2);
  await tester.pump();
  for (var step = 0; step < steps; step++) {
    await first.moveBy(aBy / steps.toDouble());
    await second.moveBy(bBy / steps.toDouble());
    await tester.pump();
  }
  return (first, second);
}

Future<void> _letGo(
  WidgetTester tester,
  (TestGesture, TestGesture) fingers,
) async {
  await fingers.$1.up();
  await fingers.$2.up();
  await tester.pumpAndSettle();
}

void main() {
  group('a pinch on a tablet', () {
    testWidgets('magnifies the sheet around the point between the fingers', (
      tester,
    ) async {
      final controller = await _openedSheet(tester);
      const between = Offset(400, 550);

      final fingers = await _pinch(
        tester,
        a: between - const Offset(0, 50),
        b: between + const Offset(0, 50),
        aBy: const Offset(0, -50),
        bBy: const Offset(0, 50),
      );

      expect(_magnification(tester).entry(0, 0), closeTo(2, 0.001));
      expect(_sheetAt(tester, between).dx, closeTo(between.dx, 0.001));
      expect(_sheetAt(tester, between).dy, closeTo(between.dy, 0.001));
      expect(
        controller.zoom,
        1,
        reason: 'nothing is engraved again while the fingers are moving',
      );
      await _letGo(tester, fingers);
    });

    testWidgets('keeps the music under the fingers as they move', (
      tester,
    ) async {
      await _openedSheet(tester);
      _scroll(tester).jumpTo(300);
      await tester.pump();
      const a = Offset(300, 500);
      const b = Offset(300, 600);

      // One finger held still and the other drawn away from it, which is a
      // pinch the scroll used to take for itself.
      final fingers = await _pinch(
        tester,
        a: a,
        b: b,
        bBy: const Offset(120, 160),
      );

      final between = (a + b + const Offset(120, 160)) / 2;
      final heldBetween = (a + b) / 2;
      expect(_sheetAt(tester, between).dx, closeTo(heldBetween.dx, 0.001));
      expect(_sheetAt(tester, between).dy, closeTo(heldBetween.dy, 0.001));
      expect(_scroll(tester).pixels, 300, reason: 'and it is not a scroll');
      await _letGo(tester, fingers);
    });

    testWidgets('lets go at that size, with the same music under the fingers', (
      tester,
    ) async {
      final controller = await _openedSheet(tester);
      _scroll(tester).jumpTo(600);
      await tester.pump();
      const between = Offset(400, 650);
      final before = _musicAt(tester, controller, between);

      final fingers = await _pinch(
        tester,
        a: between - const Offset(60, 40),
        b: between + const Offset(60, 40),
        aBy: const Offset(-30, -20),
        bBy: const Offset(30, 20),
      );
      await _letGo(tester, fingers);

      expect(controller.zoom, closeTo(1.5, 0.001));
      expect(_magnification(tester).isIdentity(), isTrue);
      final after = _musicAt(tester, controller, between);
      expect(after.line, contains(before.measure));
      expect(
        after.line,
        isNot(before.line),
        reason: 'the music is engraved again at the new size',
      );
    });

    testWidgets('zooms out around the fingers too', (tester) async {
      final controller = await _openedSheet(tester);
      _scroll(tester).jumpTo(1500);
      await tester.pump();
      const between = Offset(400, 600);
      final before = _musicAt(tester, controller, between);

      final fingers = await _pinch(
        tester,
        a: between - const Offset(0, 200),
        b: between + const Offset(0, 200),
        aBy: const Offset(0, 100),
        bBy: const Offset(0, -100),
      );
      expect(_magnification(tester).entry(0, 0), closeTo(0.5, 0.001));
      await _letGo(tester, fingers);

      expect(controller.zoom, closeTo(0.5, 0.001));
      expect(
        _musicAt(tester, controller, between).line,
        contains(before.measure),
      );
    });

    testWidgets('does not scroll, even if a finger was already scrolling', (
      tester,
    ) async {
      final controller = await _openedSheet(tester);
      _scroll(tester).jumpTo(300);
      await tester.pump();

      // The first finger moves past the touch slop on its own, which starts a
      // scroll, and only then does the second land.
      final first = await tester.startGesture(
        const Offset(400, 500),
        pointer: 1,
      );
      for (var step = 0; step < 4; step++) {
        await first.moveBy(const Offset(0, -4));
        await tester.pump();
      }
      final second = await tester.startGesture(
        const Offset(400, 650),
        pointer: 2,
      );
      await tester.pump();
      final whenThePinchStarted = _scroll(tester).pixels;
      expect(whenThePinchStarted, greaterThan(300));

      for (var step = 0; step < 20; step++) {
        await first.moveBy(const Offset(0, -3));
        await second.moveBy(const Offset(0, 3));
        await tester.pump();
        expect(_scroll(tester).pixels, whenThePinchStarted);
      }
      expect(_magnification(tester).entry(0, 0), greaterThan(1.5));

      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(controller.zoom, greaterThan(1.5));
    });

    testWidgets('pans the magnified sheet, sideways as well', (tester) async {
      await _openedSheet(tester);
      const between = Offset(400, 600);
      final fingers = await _pinch(
        tester,
        a: between - const Offset(50, 0),
        b: between + const Offset(50, 0),
        aBy: const Offset(-50, 0),
        bBy: const Offset(50, 0),
      );
      final magnified = _magnification(tester).getTranslation();

      for (var step = 0; step < 10; step++) {
        await fingers.$1.moveBy(const Offset(15, 10));
        await fingers.$2.moveBy(const Offset(15, 10));
        await tester.pump();
      }

      final panned = _magnification(tester).getTranslation();
      expect(panned.x - magnified.x, closeTo(150, 0.001));
      expect(panned.y - magnified.y, closeTo(100, 0.001));
      expect(
        _sheetAt(tester, between + const Offset(150, 100)).dx,
        closeTo(between.dx, 0.001),
      );
      await _letGo(tester, fingers);
    });

    testWidgets('but never past the edge of the sheet', (tester) async {
      await _openedSheet(tester);
      final fingers = await _pinch(
        tester,
        a: const Offset(350, 600),
        b: const Offset(450, 600),
        aBy: const Offset(-50, 0),
        bBy: const Offset(50, 0),
      );

      for (var step = 0; step < 20; step++) {
        await fingers.$1.moveBy(const Offset(40, 40));
        await fingers.$2.moveBy(const Offset(40, 40));
        await tester.pump();
      }

      expect(_sheetAt(tester, Offset.zero), Offset.zero);
      await _letGo(tester, fingers);
    });

    testWidgets('stays within the sizes the buttons are held to', (
      tester,
    ) async {
      final controller = await _openedSheet(tester);

      var fingers = await _pinch(
        tester,
        a: const Offset(400, 550),
        b: const Offset(400, 600),
        aBy: const Offset(0, -500),
        bBy: const Offset(0, 500),
      );
      expect(
        _magnification(tester).entry(0, 0),
        ScoreViewSettings.maxZoom,
      );
      await _letGo(tester, fingers);
      expect(controller.chosenZoom, ScoreViewSettings.maxZoom);

      // The widest measure does not fit at that size, so it is drawn smaller,
      // and the next pinch goes on from there.
      final drawnZoom = controller.zoom;
      expect(drawnZoom, lessThan(ScoreViewSettings.maxZoom));
      fingers = await _pinch(
        tester,
        a: const Offset(400, 100),
        b: const Offset(400, 1100),
        aBy: const Offset(0, 490),
        bBy: const Offset(0, -490),
      );
      expect(
        _magnification(tester).entry(0, 0),
        closeTo(ScoreViewSettings.minZoom / drawnZoom, 0.001),
      );
      await _letGo(tester, fingers);
      expect(controller.zoom, closeTo(ScoreViewSettings.minZoom, 0.001));
    });
  });

  testWidgets('one finger on a tablet scrolls, and does not zoom', (
    tester,
  ) async {
    final controller = await _openedSheet(tester);

    await tester.dragFrom(const Offset(400, 900), const Offset(0, -400));
    await tester.pump();

    expect(_scroll(tester).pixels, greaterThan(350));
    expect(_magnification(tester).isIdentity(), isTrue);
    expect(controller.zoom, 1);
  });

  testWidgets(
    "on a desktop the pinch is the engraver's own, as it always was",
    (tester) async {
      await _openedSheet(tester);

      final view = tester.widget<MusicScoreView>(find.byType(MusicScoreView));
      expect(view.enableZoomGestures, isTrue);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.linux,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    "on a phone or a tablet the engraver's pinch is turned off for the "
    "sheet's own",
    (tester) async {
      await _openedSheet(tester);

      final view = tester.widget<MusicScoreView>(find.byType(MusicScoreView));
      expect(view.enableZoomGestures, isFalse);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
