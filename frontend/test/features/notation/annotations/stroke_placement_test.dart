import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/notation/annotations/stroke_placement.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SheetController controller;
  setUp(() {
    controller = SheetController(
      score: parseMusicXml(
        File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
      ),
    );
  });
  tearDown(() => controller.dispose());

  /// The top line of a staff at a moment that something is written at.
  ({Offset at, int measure, StaffLayout staff}) aNote(
    ScoreLayout layout, {
    required int measure,
    int staff = 0,
  }) {
    final system = layout.systems.firstWhere(
      (system) => system.measures.any((slot) => slot.index == measure),
    );
    final slot = system.measures.firstWhere((slot) => slot.index == measure);
    return (
      at: Offset(
        system.left + slot.columnPositions.values.last,
        system.staves[staff].pageTop,
      ),
      measure: measure,
      staff: system.staves[staff],
    );
  }

  test('is drawn again where it was drawn', () {
    final layout = controller.layoutFor(800);
    final note = aNote(layout, measure: 3).at;
    final line = [note, note + const Offset(1, -2), note + const Offset(2, 1)];

    final placed = layout.pagePointsOf(layout.strokeThrough(line)!)!;

    for (final (i, point) in placed.indexed) {
      expect((point - line[i]).distance, lessThan(0.02));
    }
  });

  test('stays with its note when the music is laid out differently', () {
    final wide = controller.layoutFor(1100);
    final before = aNote(wide, measure: 5);
    final stroke = wide.strokeThrough([
      before.at + const Offset(-0.5, -1),
      before.at + const Offset(0.5, -1),
    ])!;
    expect(stroke.measure, 5);

    controller.zoom = 2;
    final narrow = controller.layoutFor(500);
    final after = aNote(narrow, measure: 5);
    expect((after.at - before.at).distance, greaterThan(5));

    final middle = boundsOfPoints(narrow.pagePointsOf(stroke)!).center;
    expect(
      (middle - after.at - const Offset(0, -1)).distance,
      lessThan(0.02),
    );
  });

  test('is off the page along with its part', () {
    final part = controller.score.parts.first;
    final layout = controller.layoutFor(800);
    final stroke = layout.strokeThrough([aNote(layout, measure: 2).at])!;
    expect(stroke.partId, part.id);

    controller.setPartVisible(part, false);

    expect(controller.layoutFor(800).pagePointsOf(stroke), isNull);
  });

  test('is held to the note of the stroke it belongs with', () {
    final layout = controller.layoutFor(800);
    final first = layout.strokeThrough([aNote(layout, measure: 2).at])!;
    final far = [aNote(layout, measure: 3).at];

    final second = layout.strokeThrough(far, companion: first)!;

    expect(second.measure, 2);
    expect(second.position, first.position);
    expect(
      (layout.pagePointsOf(second)!.single - far.single).distance,
      lessThan(0.02),
    );
  });

  test('reads back as it was written, whole numbers included', () {
    final layout = controller.layoutFor(800);
    final note = aNote(layout, measure: 3).at;
    final stroke = layout.strokeThrough([note, note + const Offset(1, 2.25)])!;
    // A server writes 1.0 as 1.
    final json = jsonEncode(stroke.toJson()).replaceAll('.0]', ']');

    expect(Stroke.fromJson(jsonDecode(json) as Map), stroke);
  });

  test('a line keeps its corners and loses what is between them', () {
    final line = [
      for (var i = 0; i <= 50; i++) Offset(i / 10, 0),
      for (var i = 1; i <= 50; i++) Offset(5, i / 10),
    ];

    expect(simplifiedLine(line, tolerance: 0.04), const [
      Offset.zero,
      Offset(5, 0),
      Offset(5, 5),
    ]);
  });
}
