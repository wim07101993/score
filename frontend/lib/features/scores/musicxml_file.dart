import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// The MusicXML in a file, as the text the API stores: UTF-8, and saying so.
///
/// A MusicXML file is not always that text as it is. It may be the compressed
/// form the specification defines (`.mxl`), a zip with the score somewhere in
/// it. And the text may be written in something other than plain UTF-8: with a
/// byte order mark in front, in UTF-16 — which XML allows, and which some of
/// the official sample scores are written in — or, in older files, in Latin-1.
/// Read as UTF-8 and nothing else, the zip is garbage, UTF-16 and Latin-1 are
/// refused as corrupt, and — everywhere but in a browser, whose decoder drops
/// it — the mark ends up at the start of the text, where the server finds text
/// before the root element.
///
/// The text is sent as UTF-8 whatever the file was written in, so a declaration
/// that names another encoding is changed to name UTF-8: left as it was, it
/// would say the document is written in something it no longer is, and the
/// server, believing it, would refuse it.
String readMusicXmlFile(List<int> bytes) {
  final document = _isZip(bytes) ? _scoreInContainer(bytes) : bytes;
  return _declaredAsUtf8(_decode(document));
}

bool _isZip(List<int> bytes) =>
    bytes.length >= 4 &&
    bytes[0] == 0x50 &&
    bytes[1] == 0x4B &&
    bytes[2] == 0x03 &&
    bytes[3] == 0x04;

/// The score in a compressed MusicXML file: the first root file
/// `META-INF/container.xml` names, which the specification says is the score.
/// A container that is missing or names nothing that is there does happen, so
/// the first MusicXML document outside `META-INF` is taken then instead.
List<int> _scoreInContainer(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);

  String? path;
  final container = archive.findFile('META-INF/container.xml')?.readBytes();
  if (container != null) {
    try {
      path = XmlDocument.parse(_decode(container))
          .findAllElements('rootfile')
          .map((rootFile) => rootFile.getAttribute('full-path'))
          .firstWhere(
            (path) => path != null && archive.findFile(path) != null,
            orElse: () => null,
          );
    } on XmlException {
      // Not readable, so no help in finding the score; the guess below is.
    }
  }
  path ??= archive.files
      .where((file) => file.isFile && !file.name.startsWith('META-INF/'))
      .map((file) => file.name)
      .where((name) => name.endsWith('.xml') || name.endsWith('.musicxml'))
      .firstOrNull;

  final score = path == null ? null : archive.findFile(path)?.readBytes();
  if (score == null) {
    throw const FormatException(
      'This compressed file does not hold a MusicXML score.',
    );
  }
  return score;
}

/// [bytes] as text, in what they are written in.
///
/// A byte order mark says so first, and so does the `<?` an XML document starts
/// with: in UTF-16 it is two bytes a character, one of them zero. Otherwise the
/// declaration does, and what it names is what the text is read as, even where
/// the bytes would also make sense as something else: `C3 A9` is `é` in UTF-8
/// and `Ã©` in Latin-1, and in a file that says it is Latin-1 it is `Ã©`. Read
/// as anything else, the wrong text would be stored — with a declaration saying
/// UTF-8 over it, so that nothing could tell any more. An encoding this cannot
/// read is refused rather than guessed at, for the same reason.
///
/// Only a file that names no encoding is guessed at. XML says it is UTF-8, and
/// one that is not valid UTF-8 is taken for Latin-1: older files were often
/// written in it without saying so.
String _decode(List<int> bytes) {
  bool startsWith(List<int> prefix) =>
      bytes.length >= prefix.length &&
      Iterable<int>.generate(prefix.length).every((i) => bytes[i] == prefix[i]);

  if (startsWith(const [0xEF, 0xBB, 0xBF])) {
    return utf8.decode(bytes.sublist(3));
  }
  if (startsWith(const [0xFF, 0xFE])) {
    return _decodeUtf16(bytes.sublist(2), bigEndian: false);
  }
  if (startsWith(const [0xFE, 0xFF])) {
    return _decodeUtf16(bytes.sublist(2), bigEndian: true);
  }
  if (startsWith(const [0x3C, 0x00, 0x3F, 0x00])) {
    return _decodeUtf16(bytes, bigEndian: false);
  }
  if (startsWith(const [0x00, 0x3C, 0x00, 0x3F])) {
    return _decodeUtf16(bytes, bigEndian: true);
  }

  final declared = _declaredEncoding(bytes);
  if (declared == null) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return latin1.decode(bytes);
    }
  }

  // The names and aliases the IANA charset registry gives these encodings,
  // which is what XML says a declaration names.
  final String Function(List<int> bytes)? decodeDeclared = switch (declared
      .trim()
      .toLowerCase()) {
    'utf-8' || 'utf8' => utf8.decode,
    'us-ascii' ||
    'ascii' ||
    'iso646-us' ||
    'iso_646.irv:1991' ||
    'ansi_x3.4-1968' ||
    'ansi_x3.4-1986' ||
    'us' ||
    'ibm367' ||
    'cp367' ||
    'csascii' => ascii.decode,
    'iso-8859-1' ||
    'iso_8859-1' ||
    'iso_8859-1:1987' ||
    'iso-ir-100' ||
    'latin1' ||
    'latin-1' ||
    'l1' ||
    'ibm819' ||
    'cp819' ||
    'csisolatin1' => latin1.decode,
    'windows-1252' || 'cp1252' || 'cswindows1252' => _decodeWindows1252,
    // Text in UTF-16 starts with a byte order mark or a zero byte, both
    // dealt with above. A declaration that could be read one byte a
    // character is not in UTF-16, whatever it says.
    'utf-16' ||
    'utf-16le' ||
    'utf-16be' => (_) => throw const FormatException('not UTF-16'),
    _ => null,
  };
  if (decodeDeclared == null) {
    throw FormatException(
      'This file is written in $declared, which cannot be read here. Save it '
      'as UTF-8 and try again.',
    );
  }
  try {
    return decodeDeclared(bytes);
  } on FormatException {
    throw FormatException(
      'This file says it is written in $declared, and it is not.',
    );
  }
}

/// The encoding the declaration at the start of [bytes] names, or `null` when
/// there is no declaration or it names none. The declaration is in ASCII
/// whatever the rest is written in, as long as that takes one byte a character.
String? _declaredEncoding(List<int> bytes) {
  final start = latin1.decode(bytes.take(256).toList());
  return _encodingInDeclaration.firstMatch(start)?[3];
}

String _decodeWindows1252(List<int> bytes) => String.fromCharCodes(
  bytes.map(
    (byte) =>
        byte >= 0x80 && byte <= 0x9F ? _windows1252From0x80[byte - 0x80] : byte,
  ),
);

/// What windows-1252 has where Latin-1 has control characters. The five bytes
/// it leaves unassigned are read as Latin-1 reads them, the way browsers do.
const _windows1252From0x80 = [
  0x20AC, 0x81, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, //
  0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0x8D, 0x017D, 0x8F, //
  0x90, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, //
  0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0x9D, 0x017E, 0x0178, //
];

String _decodeUtf16(List<int> bytes, {required bool bigEndian}) {
  final (high, low) = bigEndian ? (0, 1) : (1, 0);
  return String.fromCharCodes([
    for (var i = 0; i + 1 < bytes.length; i += 2)
      bytes[i + high] << 8 | bytes[i + low],
  ]);
}

final _encodingInDeclaration = RegExp(
  r'''^(<\?xml\s[^>]*?encoding\s*=\s*)(["'])([^"']*)\2''',
);

String _declaredAsUtf8(String text) => text.replaceFirstMapped(
  _encodingInDeclaration,
  (match) => '${match[1]}${match[2]}UTF-8${match[2]}',
);
