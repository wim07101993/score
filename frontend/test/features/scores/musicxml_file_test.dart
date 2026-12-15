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

  test('a file that is not UTF-8 is read as Latin-1', () {
    final document = _declaring('ISO-8859-1');

    expect(readMusicXmlFile(latin1.encode(document)), _score);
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
