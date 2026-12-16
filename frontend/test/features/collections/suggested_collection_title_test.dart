import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/collections/suggested_collection_title.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';

String _suggested(List<String> names, {String? folder}) =>
    suggestedCollectionTitle([
      for (final name in names)
        PickedMusicXmlFile(
          name: name,
          path: folder == null ? null : '$folder/$name',
          read: () async => '',
        ),
    ]);

void main() {
  test('is what the names of the files start with', () {
    expect(
      _suggested([
        'Real Book - 001 Autumn Leaves.mxl',
        'Real Book - 002 Blue Bossa.musicxml',
        'Real Book - 010 Cherokee.xml',
      ]),
      'Real Book',
    );
  });

  test('does not end half way through a word', () {
    expect(
      _suggested(['Fakebook Autumn Leaves.mxl', 'Fakebook All of Me.mxl']),
      'Fakebook',
    );
  });

  test('keeps a word that runs straight into the numbering', () {
    expect(_suggested(['Book1.mxl', 'Book2.mxl']), 'Book');
  });

  test('is the folder when the names have nothing in common', () {
    expect(
      _suggested(
        ['Autumn Leaves.mxl', 'Blue Bossa.mxl'],
        folder: '/home/me/scores/The Real Book',
      ),
      'The Real Book',
    );
  });

  test('is the names over the folder they happen to be in', () {
    expect(
      _suggested(
        ['Real Book - 001.mxl', 'Real Book - 002.mxl'],
        folder: '/home/me/Downloads',
      ),
      'Real Book',
    );
  });

  test('is nothing when neither says anything', () {
    expect(_suggested(['01 Autumn Leaves.mxl', '02 Blue Bossa.mxl']), '');
  });

  test('of one file is that file', () {
    expect(_suggested(['Autumn Leaves.mxl']), 'Autumn Leaves');
  });
}
