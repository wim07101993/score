import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/score_controller_extensions.dart';
import 'package:score/features/scores/widgets/score_detail/part_selector.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart';

const _examples = '../test/example_data';

String _read(String name) => File('$_examples/$name').readAsStringSync();

SheetController _controllerFor(
  String name, {
  ScoreViewSettings settings = const ScoreViewSettings.defaultView(),
}) => SheetController(
  score: parseMusicXml(_read(name)),
)..applyViewSettings(settings);

ThemeData _themeOf(Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF3B5BA5),
    brightness: brightness,
  ),
);

double _contrast(Color a, Color b) {
  final lighter = a.computeLuminance() > b.computeLuminance() ? a : b;
  final darker = identical(lighter, a) ? b : a;
  return (lighter.computeLuminance() + 0.05) /
      (darker.computeLuminance() + 0.05);
}

Future<SheetPalette> _sheet(
  WidgetTester tester,
  Brightness brightness,
) async {
  await tester.pumpWidget(
    MaterialApp(
      key: ValueKey(brightness),
      theme: _themeOf(brightness),
      home: Scaffold(
        body: ScoreSheet(
          controller: _controllerFor('BeetAnGeSample.musicxml'),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();

  final colors = tester
      .widget<MusicScoreView>(
        find.descendant(
          of: find.byType(ScoreSheet),
          matching: find.byType(MusicScoreView),
        ),
      )
      .controller
      .style
      .colors;

  return SheetPalette(
    paper: colors.background,
    ink: colors.ink,
    fadedInk: colors.editorial,
  );
}

void main() {
  group('the music on the page', _smoke);

  group('the page and the ink on it', () {
    testWidgets('are far enough apart to read, on either theme', (
      tester,
    ) async {
      for (final brightness in Brightness.values) {
        final drawn = await _sheet(tester, brightness);

        expect(
          _contrast(drawn.ink, drawn.paper),
          greaterThan(5),
          reason: 'the notes on a $brightness page',
        );
        expect(
          _contrast(
            Color.alphaBlend(drawn.fadedInk, drawn.paper),
            drawn.paper,
          ),
          greaterThan(2.5),
          reason: 'the grace notes on a $brightness page',
        );
      }
    });

    testWidgets('are the pair the theme calls for, both of them', (
      tester,
    ) async {
      final light = await _sheet(tester, Brightness.light);
      final dark = await _sheet(tester, Brightness.dark);

      expect(light, SheetPalette.light);
      expect(dark, SheetPalette.dark);
      expect(light.paper, isNot(dark.paper));
      expect(light.ink, isNot(dark.ink));
    });
  });

  group('a dark page', () {
    test('is still ink on paper, not paper on ink', () {
      expect(
        SheetPalette.dark.ink.computeLuminance(),
        lessThan(SheetPalette.dark.paper.computeLuminance()),
      );
      expect(
        SheetPalette.light.ink.computeLuminance(),
        lessThan(SheetPalette.light.paper.computeLuminance()),
      );
    });

    test('throws a fraction of the light a white page does', () {
      expect(
        SheetPalette.dark.paper.computeLuminance(),
        lessThan(SheetPalette.light.paper.computeLuminance() / 2),
      );
    });

    test('is nearer together than paper, having less room to work in', () {
      final dark = _contrast(SheetPalette.dark.ink, SheetPalette.dark.paper);
      final light = _contrast(SheetPalette.light.ink, SheetPalette.light.paper);

      expect(dark, lessThan(11));
      expect(dark, lessThan(light / 2));
    });

    test('fades a grace note less than paper does', () {
      expect(
        SheetPalette.dark.fadedInk.a,
        greaterThan(SheetPalette.light.fadedInk.a),
      );
    });
  });

  test('a page is asked for by brightness and never guessed at', () {
    expect(SheetPalette.forBrightness(Brightness.light), SheetPalette.light);
    expect(SheetPalette.forBrightness(Brightness.dark), SheetPalette.dark);
  });

  group('the lamp', () {
    test('full up is paper: white, black, and nothing else', () {
      final page = SheetPalette.lamp(brightness: SheetPalette.full);

      expect(page.paper, const Color(0xFFFFFFFF));
      expect(page.ink, const Color(0xFF000000));
      expect(page, SheetPalette.light);
    });

    test('is a share of the light a white page gives, not of a number', () {
      for (final asked in [0.25, 0.5, 0.75, 1.0]) {
        final given = SheetPalette.lamp(brightness: asked).paper
            .computeLuminance();

        expect(given, closeTo(asked, 0.02), reason: 'asked for $asked');
      }
    });

    test('turns down evenly, and never turns itself back up', () {
      var last = 0.0;
      for (var step = 0; step <= 20; step++) {
        final lamp =
            SheetPalette.dimmest +
            step * (SheetPalette.full - SheetPalette.dimmest) / 20;
        final given = SheetPalette.lamp(brightness: lamp).paper
            .computeLuminance();

        expect(given, greaterThan(last), reason: 'at $lamp');
        last = given;
      }
    });

    test('is ink on paper at every setting, and readable at all of them', () {
      for (var step = 0; step <= 10; step++) {
        final lamp =
            SheetPalette.dimmest +
            step * (SheetPalette.full - SheetPalette.dimmest) / 10;
        final page = SheetPalette.lamp(brightness: lamp, warmth: 0.5);

        expect(
          page.ink.computeLuminance(),
          lessThan(page.paper.computeLuminance()),
          reason: 'ink on paper at $lamp',
        );
        expect(
          _contrast(page.ink, page.paper),
          greaterThan(4),
          reason: 'readable at $lamp',
        );
      }
    });

    test('will not be turned below what can be read off', () {
      final toolow = SheetPalette.lamp(brightness: 0.0);
      final toohigh = SheetPalette.lamp(brightness: 4);

      expect(toolow, SheetPalette.lamp(brightness: SheetPalette.dimmest));
      expect(toohigh, SheetPalette.lamp(brightness: SheetPalette.full));
    });

    test('warmth takes away blue rather than adding light', () {
      final cool = SheetPalette.lamp(brightness: 0.4);
      final warm = SheetPalette.lamp(brightness: 0.4, warmth: 1);

      expect(warm.paper.b, lessThan(cool.paper.b));
      expect(warm.paper.r, greaterThan(cool.paper.r));
      expect(
        warm.paper.computeLuminance(),
        closeTo(cool.paper.computeLuminance(), 0.02),
      );
    });

    test('a warm page is not written on in blue-black', () {
      final warm = SheetPalette.lamp(brightness: 0.3, warmth: 1);

      expect(warm.ink.r, greaterThan(warm.ink.b));
    });
  });
}

void _smoke() {
  testWidgets('draws the score it was given', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScoreSheet(
            controller: _controllerFor('BeetAnGeSample.musicxml'),
          ),
        ),
      ),
    );
    await tester.pump();

    final controller = tester
        .widget<MusicScoreView>(find.byType(MusicScoreView))
        .controller;

    expect(controller.score.parts, hasLength(2));
    expect(controller.score.measureCount, greaterThan(0));
  });

  testWidgets('leaves an empty part out of its system, once asked to', (
    tester,
  ) async {
    final score = parseMusicXml(_read('BeetAnGeSample.musicxml'));
    for (final measure in score.parts.first.measures) {
      measure.events.clear();
    }
    final view = SheetController(score: score);
    addTearDown(view.dispose);

    Future<Set<String>> partsDrawn({required bool hideEmptyParts}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScoreSheet(
              controller: view,
              hideEmptyParts: hideEmptyParts,
            ),
          ),
        ),
      );
      await tester.pump();
      return {
        for (final system in view.layoutFor(800).systems)
          for (final staff in system.staves) staff.part.id,
      };
    }

    final all = {for (final part in score.parts) part.id};
    expect(await partsDrawn(hideEmptyParts: false), all);
    expect(await partsDrawn(hideEmptyParts: true), {score.parts.last.id});
    expect(await partsDrawn(hideEmptyParts: false), all);
  });

  test('leaves a hidden part off the page', () {
    final parts = readParts(parseMusicXml(_read('BeetAnGeSample.musicxml')));
    final view = _controllerFor(
      'BeetAnGeSample.musicxml',
      settings: ScoreViewSettings(
        transposition: 0,
        hiddenParts: [parts.first.id],
        zoom: 1,
      ),
    );

    expect(view.visibleParts, hasLength(1));
    expect(view.score.parts, hasLength(2));
    expect(view.viewSettings.hiddenParts, [parts.first.id]);
  });

  testWidgets('will not hide the last part that is left', (tester) async {
    final view = _controllerFor('BeetAnGeSample.musicxml');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PartSelector(controller: view)),
      ),
    );

    for (final chip in tester.widgetList<FilterChip>(find.byType(FilterChip))) {
      await tester.tap(find.byWidget(chip));
      await tester.pump();
    }

    expect(view.visibleParts, hasLength(1));
  });

  test('reads the score in the key the view asks for', () {
    final view = _controllerFor(
      'BeetAnGeSample.musicxml',
      settings: ScoreViewSettings(
        transposition: 3,
        hiddenParts: const [],
        zoom: 1,
      ),
    );
    expect(view.transposition.chromaticSemitones, 3);

    view.transposeTo(-2);
    expect(view.transposition.chromaticSemitones, -2);
    expect(view.viewSettings.transposition, -2);

    view.transposeTo(40);
    expect(view.viewSettings.transposition, ScoreViewSettings.maxTransposition);
  });

  test('writes out what is on screen, and it can be read back', () {
    final parts = readParts(parseMusicXml(_read('BeetAnGeSample.musicxml')));
    final view = _controllerFor(
      'BeetAnGeSample.musicxml',
      settings: ScoreViewSettings(
        transposition: 3,
        hiddenParts: [parts.first.id],
        zoom: 1,
      ),
    );

    final written = parseMusicXml(
      const MusicXmlWriter().write(view.score.withParts(view.visibleParts)),
    );

    expect(readParts(written).length, parts.length - 1);
    expect(view.score.parts, hasLength(parts.length));
  });

  testWidgets('a pinch is the size that is kept', (tester) async {
    final view = _controllerFor('BeetAnGeSample.musicxml');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScoreSheet(controller: view)),
      ),
    );
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    tester.binding.handlePointerEvent(
      PointerScrollEvent(
        position: tester.getCenter(find.byType(MusicScoreView)),
        scrollDelta: const Offset(0, -20),
      ),
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(view.viewSettings.zoom, closeTo(1.1, 0.0001));
  });
}
