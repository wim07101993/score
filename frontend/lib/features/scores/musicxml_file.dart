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

/// [bytes] as text, in whatever they turn out to be written in. A byte order
/// mark says so, and so does the `<?` an XML document starts with: in UTF-16 it
/// is two bytes a character, one of them zero. What has neither is UTF-8, and
/// what is not valid UTF-8 is taken for Latin-1, the encoding older files were
/// written in.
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
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return latin1.decode(bytes);
  }
}

String _decodeUtf16(List<int> bytes, {required bool bigEndian}) {
  final (high, low) = bigEndian ? (0, 1) : (1, 0);
  return String.fromCharCodes([
    for (var i = 0; i + 1 < bytes.length; i += 2)
      bytes[i + high] << 8 | bytes[i + low],
  ]);
}

final _encodingInDeclaration = RegExp(
  r'''^(<\?xml\s[^>]*?encoding\s*=\s*)(["'])[^"']*\2''',
);

String _declaredAsUtf8(String text) => text.replaceFirstMapped(
  _encodingInDeclaration,
  (match) => '${match[1]}${match[2]}UTF-8${match[2]}',
);
