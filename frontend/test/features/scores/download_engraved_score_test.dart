import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:behaviour/behaviour.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/scores/behaviours/download_engraved_score.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:songbird_score/songbird_score.dart' as songbird;

class _SavedFiles() extends FilePickerPlatform {
  final Map<String, Uint8List> files = {};

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    files[fileName] = bytes;
    return Uri.file('/$fileName');
  }
}

/// [count] whole notes, each a measure.
songbird.Score _longScore(int count) => parseMusicXml('''
<score-partwise version="4.0">
  <part-list><score-part id="P1"><part-name>Flute</part-name></score-part></part-list>
  <part id="P1">
${List.generate(count, (i) => '<measure number="${i + 1}"><note><pitch><step>C</step><octave>5</octave></pitch><duration>4</duration><type>whole</type></note></measure>').join('\n')}
  </part>
</score-partwise>''');

Future<ui.Image> _decoded(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  return (await codec.getNextFrame()).image;
}

void main() {
  late _SavedFiles saved;

  setUp(() => FilePickerPlatform.instance = saved = _SavedFiles());

  Future<void> download(
    WidgetTester tester,
    songbird.Score music,
    EngravedScoreFormat format, {
    bool hideEmptyParts = false,
    SheetLayout layout = const SheetLayout(),
  }) async {
    final result = await tester.runAsync(
      () async => await DownloadEngravedScore(monitor: null)(
        DownloadEngravedScoreParams(
          metadata: Score(
            id: 'song',
            lastChangedAt: DateTime.utc(2026),
            work: const Work(title: 'What? A/B'),
          ),
          music: music,
          hideEmptyParts: hideEmptyParts,
          layout: layout,
          format: format,
        ),
      ),
    );
    expect(result, isA<Success<void>>(), reason: '$result');
  }

  songbird.Score beethoven() => parseMusicXml(
    File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
  );

  testWidgets('saves a PDF of A4 pages under the title of the score', (
    tester,
  ) async {
    await download(tester, beethoven(), EngravedScoreFormat.pdf);

    expect(saved.files.keys, ['What_ A_B.pdf']);
    final pdf = latin1.decode(saved.files.values.single);
    expect(pdf, startsWith('%PDF-'));
    expect(pdf, contains(RegExp(r'/MediaBox \[0 0 595\.\d+ 841\.\d+\]')));
  });

  testWidgets('saves a long score as a PDF of several pages', (tester) async {
    await download(tester, _longScore(600), EngravedScoreFormat.pdf);

    final pdf = latin1.decode(saved.files.values.single);
    expect('/MediaBox'.allMatches(pdf).length, greaterThan(1));
  });

  testWidgets('saves an image as wide as the page', (tester) async {
    await download(tester, beethoven(), EngravedScoreFormat.png);

    expect(saved.files.keys, ['What_ A_B.png']);
    final image = await tester.runAsync(
      () => _decoded(saved.files.values.single),
    );
    expect(image!.width, closeTo(1920, 1));
    expect(image.height, lessThanOrEqualTo(8192));
  });

  testWidgets('makes the image of a long score no longer than can be drawn', (
    tester,
  ) async {
    await download(tester, _longScore(2000), EngravedScoreFormat.png);

    final image = await tester.runAsync(
      () => _decoded(saved.files.values.single),
    );
    expect(image!.height, closeTo(8192, 1));
    expect(image.width, lessThan(1920));
  });

  testWidgets('leaves the score on the screen as it was', (tester) async {
    final music = beethoven();
    String? abbreviations() =>
        music.parts.map((part) => part.abbreviation).join('|');
    final before = abbreviations();

    await download(
      tester,
      music,
      EngravedScoreFormat.pdf,
      hideEmptyParts: true,
    );

    expect(abbreviations(), before);
  });

  testWidgets('is laid out the way the reader set it', (tester) async {
    await download(tester, _longScore(20), EngravedScoreFormat.png);
    final before = await tester.runAsync(
      () => _decoded(saved.files.values.single),
    );

    await download(
      tester,
      _longScore(20),
      EngravedScoreFormat.png,
      layout: const SheetLayout(measuresPerLine: 2),
    );
    final after = await tester.runAsync(
      () => _decoded(saved.files.values.single),
    );

    expect(after!.height, greaterThan(before!.height));
  });
}
