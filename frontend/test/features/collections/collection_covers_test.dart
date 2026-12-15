@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/collections/storage/collection_covers_io.dart';

void main() {
  late Directory directory;
  late FileCollectionCovers covers;

  const digest =
      '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08';

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('collection_covers');
    addTearDown(() => directory.delete(recursive: true));
    covers = FileCollectionCovers(directory: directory);
  });

  test('a cover that is written is read back, under its digest', () async {
    await covers.write(digest, const [1, 2, 3]);

    expect(await covers.read(digest), [1, 2, 3]);
    expect(File('${directory.path}/$digest.cover').existsSync(), isTrue);
  });

  test('one that is not here is nothing, not an error', () async {
    expect(await covers.read(digest), isNull);
    await covers.remove(digest);
  });

  test('the covers it holds are listed by their digests', () async {
    await covers.write(digest, const [1, 2, 3]);
    File('${directory.path}/other.cover.writing').writeAsBytesSync([1]);

    expect(await covers.digests(), [digest]);
  });

  test('let go of, it is gone', () async {
    await covers.write(digest, const [1, 2, 3]);
    await covers.remove(digest);

    expect(await covers.read(digest), isNull);
    expect(directory.listSync(), isEmpty);
  });
}
