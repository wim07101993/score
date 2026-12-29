import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart';

const _phone = Size(390, 844);
const _tablet = Size(800, 1200);

/// A score for voice and piano, both of them named, on a sheet as large as
/// [screen].
Future<SheetController> _openedSheet(WidgetTester tester, Size screen) async {
  final controller = SheetController(
    score: parseMusicXml(
      File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
    ),
  );
  addTearDown(controller.dispose);
  addTearDown(tester.view.reset);
  await _turnTo(tester, screen);
  await tester.pumpWidget(
    MaterialApp(home: ScoreSheet(controller: controller)),
  );
  await tester.pump();
  return controller;
}

Future<void> _turnTo(WidgetTester tester, Size screen) async {
  tester.view
    ..physicalSize = screen
    ..devicePixelRatio = 1;
  await tester.pump();
  await tester.pump();
}

ScoreLayout _drawnLayout(WidgetTester tester) =>
    tester.widget<ScoreCanvas>(find.byType(ScoreCanvas)).layout;

List<String> _namesOn(ScoreLayout layout) => [
  for (final system in layout.systems)
    for (final element in system.elements)
      if (element is TextElement && element.role == ElementRole.partName)
        element.text,
];

void main() {
  testWidgets('a phone gives its width to the music', (tester) async {
    final controller = await _openedSheet(tester, _phone);

    final layout = _drawnLayout(tester);
    expect(_namesOn(layout), isEmpty);
    final measures = layout.systems.first.measures;
    final musicWidth =
        (measures.last.right - measures.first.left) * controller.staffSpace;
    expect(musicWidth, greaterThan(_phone.width * 0.8));
  });

  testWidgets('a phone names the parts once empty ones are left out', (
    tester,
  ) async {
    final controller = await _openedSheet(tester, _phone);
    controller.style = controller.style.copyWith(hideEmptyParts: true);
    await tester.pump();

    expect(_namesOn(_drawnLayout(tester)), ['Voice', 'Piano']);
    expect(controller.style.pageMargin, 0);

    controller.showOnlyParts([controller.score.parts.first]);
    await tester.pump();
    expect(_namesOn(_drawnLayout(tester)), isEmpty);
  });

  testWidgets('a tablet still names the parts', (tester) async {
    final controller = await _openedSheet(tester, _tablet);

    expect(_namesOn(_drawnLayout(tester)), ['Voice', 'Piano']);
    expect(controller.style.pageMargin, const EngravingStyle().pageMargin);
  });

  testWidgets('turning the screen names the parts, and turning it back '
      'does not', (tester) async {
    final controller = await _openedSheet(tester, _phone);

    await _turnTo(tester, _phone.flipped);
    expect(_namesOn(_drawnLayout(tester)), ['Voice', 'Piano']);
    expect(controller.style.pageMargin, const EngravingStyle().pageMargin);

    await _turnTo(tester, _phone);
    expect(_namesOn(_drawnLayout(tester)), isEmpty);
    expect(controller.style.pageMargin, 0);
  });

  testWidgets('the names stay in the score that is written out', (
    tester,
  ) async {
    final controller = await _openedSheet(tester, _phone);

    for (final part in controller.score.parts) {
      expect(part.printName, isTrue);
      expect(part.printAbbreviation, isTrue);
    }
    expect(
      const MusicXmlWriter().write(controller.score),
      isNot(contains('<part-name print-object="no"')),
    );
  });

  testWidgets('turning the screen at the end of the score stays at the end, '
      'and is no change to the view', (tester) async {
    final controller = await _openedSheet(tester, _phone);
    var changes = 0;
    controller.addListener(() => changes++);
    ScrollPosition scroll() =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    scroll().jumpTo(scroll().maxScrollExtent);
    await tester.pump();

    await _turnTo(tester, _phone.flipped);

    expect(scroll().pixels, scroll().maxScrollExtent);
    expect(changes, 0);
  });

  testWidgets('the end of the score clears the bar of the system', (
    tester,
  ) async {
    await _openedSheet(tester, _phone);
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final before = scroll.maxScrollExtent;

    tester.view.padding = const FakeViewPadding(bottom: 48);
    await tester.pump();

    expect(scroll.maxScrollExtent, before + 48);
  });

  testWidgets('a narrow sheet stays clear of what covers the sides', (
    tester,
  ) async {
    final controller = await _openedSheet(tester, const Size(568, 320));
    tester.view.padding = const FakeViewPadding(left: 48, right: 32);
    await tester.pump();

    final canvas = tester.getRect(find.byType(ScoreCanvas));
    final line = _drawnLayout(tester).systems.first;
    final left = canvas.left + line.left * controller.staffSpace;
    expect(left, greaterThan(48));
    expect(
      left + line.width * controller.staffSpace,
      lessThanOrEqualTo(568 - 32),
    );
  });

  testWidgets('a window of 600 wide is a page, and a narrower one is not', (
    tester,
  ) async {
    await _openedSheet(tester, const Size(600, 960));
    expect(_namesOn(_drawnLayout(tester)), ['Voice', 'Piano']);

    await _turnTo(tester, const Size(599, 960));
    expect(_namesOn(_drawnLayout(tester)), isEmpty);
  });

  testWidgets('a narrow sheet in a wide window is still a page', (
    tester,
  ) async {
    final controller = await _openedSheet(tester, _tablet);
    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            SizedBox(width: 427, child: ScoreSheet(controller: controller)),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(_namesOn(_drawnLayout(tester)), ['Voice', 'Piano']);
    expect(controller.style.pageMargin, const EngravingStyle().pageMargin);
  });

  testWidgets('another sheet on the same score does not engrave it again', (
    tester,
  ) async {
    final controller = await _openedSheet(tester, _phone);
    final drawn = _drawnLayout(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Stack(children: [ScoreSheet(controller: controller)]),
      ),
    );
    await tester.pump();

    expect(_drawnLayout(tester), same(drawn));
  });
}
