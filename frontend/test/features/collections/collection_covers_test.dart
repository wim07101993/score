@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/storage/collection_covers_io.dart';

void main() {
  late Directory directory;
  late FileCollectionCovers covers;

  final cover = CollectionCover(
    image: Uint8List.fromList(const [1, 2, 3]),
    etag: '"abc"',
    collectionLastChangedAt: DateTime.utc(2026, 9),
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('collection_covers');
    addTearDown(() => directory.delete(recursive: true));
    covers = FileCollectionCovers(directory: directory);
  });

  test('a cover that is written is read back, as a file of its own', () async {
    await covers.write('book', cover);

    final back = (await covers.read('book'))!;
    expect(back.image, [1, 2, 3]);
    expect(back.etag, '"abc"');
    expect(back.collectionLastChangedAt, DateTime.utc(2026, 9));
    expect(File('${directory.path}/book.cover').existsSync(), isTrue);
  });

  test('one that is not here is nothing, not an error', () async {
    expect(await covers.read('book'), isNull);
    await covers.remove('book');
  });

  test('a file that is not a cover is not one', () async {
    File('${directory.path}/book.cover').writeAsBytesSync([1, 2, 3]);

    expect(await covers.read('book'), isNull);
  });

  test('the covers it holds are listed by their collections', () async {
    await covers.write('book', cover);
    File('${directory.path}/other.cover.writing').writeAsBytesSync([1]);

    expect(await covers.collectionIds(), ['book']);
  });

  test('let go of, it is gone', () async {
    await covers.write('book', cover);
    await covers.remove('book');

    expect(await covers.read('book'), isNull);
    expect(directory.listSync(), isEmpty);
  });
}
