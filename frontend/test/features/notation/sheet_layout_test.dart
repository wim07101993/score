import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart';

/// Eight measures, of which the fifth starts a line on the printed page.
String _sample() =>
    File('assets/sheet_layout_sample.musicxml').readAsStringSync();

void main() {
  late SheetController controller;

  Future<ScoreLayout> drawn(
    WidgetTester tester,
    SheetLayout layout, {
    Size screen = const Size(1200, 900),
  }) async {
    tester.view
      ..physicalSize = screen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ScoreSheet(controller: controller, layout: layout),
      ),
    );
    await tester.pump();
    await tester.pump();
    return tester.widget<ScoreCanvas>(find.byType(ScoreCanvas)).layout;
  }

  List<int> measuresPerLine(ScoreLayout layout) => [
    for (final line in layout.systems) line.measures.length,
  ];

  setUp(() => controller = SheetController(score: parseMusicXml(_sample())));
  tearDown(() => controller.dispose());

  test('left alone is what the engraver does by itself', () {
    expect(
      const SheetLayout().applyTo(const EngravingStyle()),
      const EngravingStyle(),
    );
  });

  testWidgets(
    'lines end where the printed page ends them, unless told not to',
    (
      tester,
    ) async {
      const wide = Size(2400, 900);
      expect(
        measuresPerLine(await drawn(tester, const SheetLayout(), screen: wide)),
        [4, 4],
      );
      expect(
        measuresPerLine(
          await drawn(
            tester,
            const SheetLayout(followsPrintedLines: false),
            screen: wide,
          ),
        ),
        [8],
      );
      expect(
        const MusicXmlWriter().write(controller.score),
        contains('new-system="yes"'),
        reason: 'the score itself keeps them',
      );
    },
  );

  testWidgets('a set number of measures goes before the printed lines', (
    tester,
  ) async {
    expect(
      measuresPerLine(
        await drawn(tester, const SheetLayout(measuresPerLine: 3)),
      ),
      [3, 3, 2],
    );
  });

  testWidgets('more room between staves and lines makes the page longer', (
    tester,
  ) async {
    final own = await drawn(tester, const SheetLayout());
    final staves = await drawn(tester, const SheetLayout(staffSpacing: 2));
    final lines = await drawn(tester, const SheetLayout(lineSpacing: 2));

    expect(staves.size.height, greaterThan(own.size.height));
    expect(lines.size.height, greaterThan(own.size.height));
  });

  testWidgets('more room between notes puts fewer measures on a line', (
    tester,
  ) async {
    final own = await drawn(tester, const SheetLayout());
    final roomy = await drawn(tester, const SheetLayout(noteSpacing: 2));

    expect(roomy.systems.length, greaterThan(own.systems.length));
  });

  testWidgets('the whole range of every setting stays on a phone', (
    tester,
  ) async {
    const phone = Size(360, 640);
    for (final share in [SheetLayout.smallest, SheetLayout.largest]) {
      final layout = await drawn(
        tester,
        SheetLayout(
          noteSpacing: share,
          staffSpacing: share,
          lineSpacing: share,
          lyricSize: share,
          chordSize: share,
        ),
        screen: phone,
      );
      for (final line in layout.systems) {
        expect(
          (line.left + line.width) * controller.staffSpace,
          lessThanOrEqualTo(phone.width - 32 + 0.5),
        );
      }
    }
  });
}
