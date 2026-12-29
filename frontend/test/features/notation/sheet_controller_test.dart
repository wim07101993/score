import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/scores/score_controller_extensions.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart';

const _phone = Size(390, 844);
const _tablet = Size(800, 1200);

/// The score in [file], by default one for voice and piano, both of them named,
/// on a sheet as large as [screen].
Future<SheetController> _openedSheet(
  WidgetTester tester,
  Size screen, {
  String file = 'BeetAnGeSample',
}) async {
  final controller = SheetController(
    score: parseMusicXml(
      File('../test/example_data/$file.musicxml').readAsStringSync(),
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

/// A score of [count] whole notes, each a measure, with a line of the printed
/// page that starts at measure [printedLineFrom].
String _measures(int count, {required int printedLineFrom}) =>
    '''
<score-partwise version="4.0">
  <part-list><score-part id="P1"><part-name>Flute</part-name></score-part></part-list>
  <part id="P1">
${List.generate(count, (i) => _measure(i + 1, startsLine: i + 1 == printedLineFrom)).join('\n')}
  </part>
</score-partwise>''';

String _measure(int number, {required bool startsLine}) =>
    '''
<measure number="$number">
  ${startsLine ? '<print new-system="yes"/>' : ''}
  <note><pitch><step>C</step><octave>5</octave></pitch><duration>4</duration><type>whole</type></note>
</measure>''';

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

    expect(
      _namesOn(_drawnLayout(tester)),
      containsAllInOrder(['Voice', 'Piano']),
    );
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

  testWidgets('turning the screen at the end of the score and back stays at '
      'the end, and is no change to the view', (tester) async {
    final controller = await _openedSheet(tester, _phone);
    var changes = 0;
    controller.addListener(() => changes++);
    ScrollPosition scroll() =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    scroll().jumpTo(scroll().maxScrollExtent);
    await tester.pump();

    await _turnTo(tester, _phone.flipped);
    expect(scroll().pixels, greaterThan(0));

    await _turnTo(tester, _phone);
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

  for (final (file, screen, zoom) in [
    ('BrahWiMeSample', const Size(360, 640), 1.0),
    ('BrahWiMeSample', _phone, 1.5),
    ('BrahWiMeSample', _phone, 4.0),
    ('BrahWiMeSample', _tablet, 2.0),
    ('BeetAnGeSample', _phone, 1.5),
    ('BeetAnGeSample', _tablet, 4.0),
  ]) {
    testWidgets('$file at $zoom on ${screen.width} stays on the screen', (
      tester,
    ) async {
      final controller = await _openedSheet(tester, screen, file: file);
      controller.zoom = zoom;
      await tester.pump();

      final canvas = tester.getRect(find.byType(ScoreCanvas));
      final layout = _drawnLayout(tester);
      for (final line in layout.systems) {
        expect(
          canvas.left + (line.left + line.width) * controller.staffSpace,
          lessThanOrEqualTo(screen.width - 16 + 0.5),
        );
      }
      final title = layout.headerElements.whereType<TextElement>().first;
      expect(
        title.measuredWidth * controller.staffSpace,
        lessThanOrEqualTo(screen.width - 32),
      );
    });
  }

  testWidgets('music that is held back keeps the zoom that was asked for, and '
      'zooms out from what is on screen', (tester) async {
    final controller = await _openedSheet(
      tester,
      _phone,
      file: 'BrahWiMeSample',
    );
    controller.zoom = 3;
    await tester.pump();
    final drawn = controller.zoom;
    expect(drawn, lessThan(1.5));
    expect(controller.viewSettings.zoom, 3);

    controller.zoomIn();
    await tester.pump();
    expect(controller.viewSettings.zoom, 3);

    controller.zoomOut();
    await tester.pump();
    expect(controller.zoom, closeTo(drawn / 1.2, 0.001));
    expect(controller.viewSettings.zoom, closeTo(drawn / 1.2, 0.001));
  });

  testWidgets('a tablet that is zoomed in gives its width to the music', (
    tester,
  ) async {
    final controller = await _openedSheet(tester, _tablet);
    controller.zoom = 2;
    await tester.pump();
    expect(_namesOn(_drawnLayout(tester)), isEmpty);
    expect(controller.style.pageMargin, 0);

    controller.zoom = 1;
    await tester.pump();
    expect(_namesOn(_drawnLayout(tester)), ['Voice', 'Piano']);
  });

  testWidgets('with empty parts left out every line names its parts, also '
      'without abbreviations', (tester) async {
    final controller = await _openedSheet(tester, _phone);
    for (final part in controller.score.parts) {
      part.abbreviation = null;
    }
    controller.style = controller.style.copyWith(hideEmptyParts: true);
    await tester.pump();

    for (final line in _drawnLayout(tester).systems) {
      final named = line.elements.whereType<TextElement>().where(
        (element) => element.role == ElementRole.partName,
      );
      expect(named, hasLength({for (final s in line.staves) s.part}.length));
    }
    expect(controller.score.parts.map((part) => part.abbreviation), [
      null,
      null,
    ]);
  });

  testWidgets('a phone does not follow the line breaks of the printed page, '
      'and leaves them in the score', (tester) async {
    final controller = await _openedSheet(tester, _tablet);
    controller.replaceScore(
      parseMusicXml(_measures(4, printedLineFrom: 2)),
    );
    await tester.pumpAndSettle();
    int measuresOnFirstLine() =>
        _drawnLayout(tester).systems.first.measures.length;
    expect(measuresOnFirstLine(), 1);

    await _turnTo(tester, _phone);
    expect(measuresOnFirstLine(), greaterThan(1));
    expect(
      const MusicXmlWriter().write(controller.score),
      contains('new-system="yes"'),
    );
  });
}
