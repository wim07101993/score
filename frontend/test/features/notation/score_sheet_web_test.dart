@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

const _oneNote = '''
<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <part-list><score-part id="P1"><part-name>Flute</part-name></score-part></part-list>
  <part id="P1">
    <measure number="1">
      <attributes><divisions>1</divisions><time><beats>4</beats><beat-type>4</beat-type></time><clef><sign>G</sign><line>2</line></clef></attributes>
      <note><pitch><step>C</step><octave>5</octave></pitch><duration>4</duration><type>whole</type></note>
    </measure>
  </part>
</score-partwise>''';

void main() {
  // The pinch on the web is right as it is, so the sheet adds none of its own
  // there: a pinch on top of the one that is there would only fight it.
  testWidgets('on the web the sheet adds no pinch of its own', (tester) async {
    final controller = SheetController(score: parseMusicXml(_oneNote));
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(home: ScoreSheet(controller: controller)),
    );

    final view = tester.widget<MusicScoreView>(find.byType(MusicScoreView));
    expect(view.enableZoomGestures, isTrue);
    expect(view.scrollController, isNull);
    expect(
      find.ancestor(
        of: find.byType(MusicScoreView),
        matching: find.byType(ScrollConfiguration),
      ),
      findsOneWidget,
      reason: "the app's own, and none of the sheet's",
    );
  });
}
