import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/annotations/annotations_controller.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';

void main() {
  late AnnotationsController annotations;
  late SheetController controller;

  Future<void> open(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(800, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    controller = SheetController(
      score: parseMusicXml(
        File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
      ),
      minZoom: 0.5,
      maxZoom: 4,
    )..zoom = 2;
    addTearDown(controller.dispose);
    annotations = AnnotationsController();
    addTearDown(annotations.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ScoreSheet(controller: controller, annotations: annotations),
      ),
    );
    await tester.pump();
  }

  double scrolled(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

  Future<void> pickUpPencil(WidgetTester tester) async {
    annotations.startDrawing();
    await tester.pump();
  }

  // The view around the engraver's differs per platform, and with it who is
  // told about the fingers.
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.linux,
  });

  testWidgets('a finger scrolls until the pencil is picked up', (
    tester,
  ) async {
    await open(tester);

    await tester.dragFrom(const Offset(400, 400), const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(annotations.strokes, isEmpty);
    final before = scrolled(tester);
    expect(before, greaterThan(50));

    await pickUpPencil(tester);
    expect(scrolled(tester), before, reason: 'the music should stay put');

    await tester.dragFrom(const Offset(400, 400), const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(annotations.strokes, hasLength(1));
    expect(scrolled(tester), before);

    annotations.stopDrawing();
    await tester.pump();
    expect(scrolled(tester), before);
  }, variant: platforms);

  testWidgets('two fingers scroll while drawing, and draw nothing', (
    tester,
  ) async {
    await open(tester);
    await pickUpPencil(tester);
    final zoom = controller.zoom;

    final first = await tester.startGesture(const Offset(300, 400), pointer: 1);
    await first.moveBy(const Offset(0, -10));
    final second = await tester.startGesture(
      const Offset(500, 400),
      pointer: 2,
    );
    for (var i = 0; i < 10; i++) {
      await first.moveBy(const Offset(0, -10));
      await second.moveBy(const Offset(0, -10));
      await tester.pump();
    }
    await first.up();
    await second.up();
    await tester.pumpAndSettle();

    expect(annotations.strokes, isEmpty);
    expect(scrolled(tester), closeTo(100, 6));
    expect(controller.zoom, closeTo(zoom, 0.05));
  }, variant: platforms);

  testWidgets('two fingers spreading while drawing zoom', (tester) async {
    await open(tester);
    controller.zoom = 1;
    await pickUpPencil(tester);

    final first = await tester.startGesture(const Offset(300, 300), pointer: 1);
    final second = await tester.startGesture(
      const Offset(500, 300),
      pointer: 2,
    );
    for (var i = 0; i < 10; i++) {
      await first.moveBy(const Offset(-5, 0));
      await second.moveBy(const Offset(5, 0));
      await tester.pump();
    }
    await first.up();
    await second.up();
    await tester.pumpAndSettle();

    expect(annotations.strokes, isEmpty);
    expect(controller.zoom, closeTo(1.5, 0.05));
  }, variant: platforms);

  testWidgets('with a pen, the pen draws and a finger scrolls', (tester) async {
    await open(tester);
    await pickUpPencil(tester);

    await tester.dragFrom(
      const Offset(300, 300),
      const Offset(60, 0),
      kind: PointerDeviceKind.stylus,
    );
    await tester.pump();
    expect(annotations.strokes, hasLength(1));

    await tester.dragFrom(const Offset(400, 400), const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(annotations.strokes, hasLength(1));
    expect(scrolled(tester), greaterThan(50));
  }, variant: platforms);

  testWidgets('a hand resting next to a pen does nothing', (tester) async {
    await open(tester);
    await pickUpPencil(tester);

    final pen = await tester.startGesture(
      const Offset(300, 300),
      pointer: 1,
      kind: PointerDeviceKind.stylus,
    );
    final hand = await tester.startGesture(const Offset(500, 500), pointer: 2);
    await hand.moveBy(const Offset(0, -80));
    await pen.moveBy(const Offset(50, 0));
    await pen.up();
    await hand.up();
    await tester.pumpAndSettle();

    expect(annotations.strokes, hasLength(1));
    expect(scrolled(tester), 0);
  });

  testWidgets('the eraser takes the strokes it touches, undone at once', (
    tester,
  ) async {
    await open(tester);
    await pickUpPencil(tester);
    for (final y in [200.0, 300.0, 400.0]) {
      await tester.dragFrom(Offset(300, y), const Offset(100, 0));
      await tester.pump();
    }
    final drawn = annotations.strokes;
    expect(drawn, hasLength(3));

    annotations.toggleEraser();
    await tester.pump();
    await tester.timedDragFrom(
      const Offset(350, 170),
      const Offset(0, 160),
      const Duration(milliseconds: 300),
    );
    await tester.pump();
    expect(annotations.strokes, [drawn.last]);

    annotations.undo();
    expect(annotations.strokes, drawn);
  });
}
