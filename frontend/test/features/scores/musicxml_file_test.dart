import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/scores/musicxml_file.dart';

const _score = '''
<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <work><work-title>Après un rêve</work-title></work>
  <part-list><score-part id="P1"><part-name>Voice</part-name></score-part></part-list>
  <part id="P1"><measure number="1"/></part>
</score-partwise>
''';

String _declaring(String encoding) =>
    _score.replaceFirst('encoding="UTF-8"', 'encoding="$encoding"');

List<int> _utf16(String text, {required bool bigEndian}) => [
  for (final unit in text.codeUnits)
    ...(bigEndian ? [unit >> 8, unit & 0xFF] : [unit & 0xFF, unit >> 8]),
];

List<int> _zip(Map<String, String> files) {
  final archive = Archive();
  for (final MapEntry(:key, :value) in files.entries) {
    archive.addFile(ArchiveFile.string(key, value));
  }
  return ZipEncoder().encode(archive);
}

void main() {
  test('a UTF-8 file is read as it is', () {
    expect(readMusicXmlFile(utf8.encode(_score)), _score);
  });

  test('the byte order mark in front of UTF-8 is not part of the score', () {
    // Sent along, it is text before the root element, and the server refuses
    // the document for it.
    expect(
      readMusicXmlFile([0xEF, 0xBB, 0xBF, ...utf8.encode(_score)]),
      _score,
    );
  });

  test('UTF-16 is read, and then declared as the UTF-8 it is sent as', () {
    final document = _declaring('UTF-16');

    expect(
      readMusicXmlFile([0xFF, 0xFE, ..._utf16(document, bigEndian: false)]),
      _score,
    );
    expect(
      readMusicXmlFile([0xFE, 0xFF, ..._utf16(document, bigEndian: true)]),
      _score,
    );
    expect(readMusicXmlFile(_utf16(document, bigEndian: false)), _score);
    expect(readMusicXmlFile(_utf16(document, bigEndian: true)), _score);
  });

  group('the encoding a file declares', () {
    // A title in each encoding, followed by what it reads as. C3 A9 is é in
    // UTF-8 and Ã© in Latin-1: which it is depends on what the file says.
    List<int> titled(String encoding, List<int> title) => [
      ...ascii.encode(
        '<?xml version="1.0" encoding="$encoding"?>\n'
        '<score-partwise><work><work-title>',
      ),
      ...title,
      ...ascii.encode('</work-title></work></score-partwise>\n'),
    ];
    String expected(String title) =>
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<score-partwise><work><work-title>$title</work-title></work>'
        '</score-partwise>\n';

    test('is what it is read as, even where UTF-8 would read it too', () {
      expect(
        readMusicXmlFile(titled('ISO-8859-1', [0xC3, 0xA9])),
        expected('Ã©'),
      );
      expect(readMusicXmlFile(titled('UTF-8', [0xC3, 0xA9])), expected('é'));
    });

    test('is read as Latin-1 by any of its names', () {
      for (final name in ['ISO-8859-1', 'iso_8859-1', 'latin1', 'L1']) {
        expect(
          readMusicXmlFile(titled(name, [0x41, 0x70, 0x72, 0xE8, 0x73])),
          expected('Après'),
          reason: name,
        );
      }
      expect(readMusicXmlFile(latin1.encode(_declaring('ISO-8859-1'))), _score);
    });

    test('is read as windows-1252, which is not Latin-1', () {
      // 80 and 93–94 are the euro sign and curly quotes in windows-1252, and
      // control characters in Latin-1.
      expect(
        readMusicXmlFile(titled('windows-1252', [0x93, 0x80, 0xE9, 0x94])),
        expected('“€é”'),
      );
    });

    test('is read as ASCII', () {
      expect(
        readMusicXmlFile(titled('US-ASCII', ascii.encode('Ave'))),
        expected('Ave'),
      );
    });

    test('is not taken back when the bytes are not written in it', () {
      expect(
        () => readMusicXmlFile(titled('UTF-8', [0xE8])),
        throwsA(
          isFormatException.having(
            (e) => e.message,
            'message',
            contains('UTF-8'),
          ),
        ),
      );
      expect(
        () => readMusicXmlFile(titled('US-ASCII', [0xE8])),
        throwsFormatException,
      );
      expect(
        () => readMusicXmlFile(titled('UTF-16', ascii.encode('Ave'))),
        throwsFormatException,
      );
    });

    test('is refused when it cannot be read, rather than guessed at', () {
      expect(
        () => readMusicXmlFile(titled('Shift_JIS', [0x82, 0xA0])),
        throwsA(
          isFormatException.having(
            (e) => e.message,
            'message',
            contains('Shift_JIS'),
          ),
        ),
      );
    });

    test('comes after a byte order mark, which says it first', () {
      expect(
        readMusicXmlFile([
          0xEF,
          0xBB,
          0xBF,
          ...titled('ISO-8859-1', [0xC3, 0xA9]),
        ]),
        expected('é'),
      );
    });

    test('is guessed at only when there is none', () {
      final undeclared = utf8.encode(
        '<score-partwise><work><work-title>é</work-title></work>'
        '</score-partwise>',
      );
      expect(readMusicXmlFile(undeclared), utf8.decode(undeclared));
      expect(
        readMusicXmlFile([
          ...ascii.encode('<?xml version="1.0"?><work-title>'),
          0xE8,
          ...ascii.encode('</work-title>'),
        ]),
        '<?xml version="1.0"?><work-title>è</work-title>',
      );
    });
  });

  test('a declaration in single quotes is declared as UTF-8 too', () {
    final document = _score.replaceFirst(
      '<?xml version="1.0" encoding="UTF-8"?>',
      "<?xml version='1.0' encoding='UTF-16' standalone='no'?>",
    );

    expect(
      readMusicXmlFile([0xFF, 0xFE, ..._utf16(document, bigEndian: false)]),
      startsWith("<?xml version='1.0' encoding='UTF-8' standalone='no'?>"),
    );
  });

  group('a compressed file', () {
    test('is read for the score its container names', () {
      final file = _zip({
        'META-INF/container.xml': '''
<?xml version="1.0" encoding="UTF-8"?>
<container>
  <rootfiles>
    <rootfile full-path="scores/apres.musicxml"
              media-type="application/vnd.recordare.musicxml+xml"/>
    <rootfile full-path="cover.xml" media-type="application/xml"/>
  </rootfiles>
</container>
''',
        'cover.xml': '<cover/>',
        'scores/apres.musicxml': _score,
      });

      expect(readMusicXmlFile(file), _score);
    });

    test('without a container is read for the score in it', () {
      final file = _zip({
        'META-INF/other.xml': '<other/>',
        'apres.xml': _score,
      });

      expect(readMusicXmlFile(file), _score);
    });

    test('without a score in it is refused', () {
      final file = _zip({'readme.txt': 'nothing to see'});

      expect(() => readMusicXmlFile(file), throwsFormatException);
    });
  });
}
