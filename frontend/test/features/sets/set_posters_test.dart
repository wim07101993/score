@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/sets/storage/set_posters_io.dart';

final _old = Uint8List.fromList([1, 2, 3]);
final _new = Uint8List.fromList([4, 5, 6]);

void main() {
  late Directory directory;
  late FileSetPosters posters;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('set_posters');
    addTearDown(() => directory.delete(recursive: true));
    posters = FileSetPosters(directory: directory);
  });

  test('a picture that is kept is read back by its digest', () async {
    await posters.write('gig', 'abc', _old);

    expect(await posters.read('gig', 'abc'), _old);
    expect(await posters.read('gig', 'another'), isNull);
    expect(await posters.read('another gig', 'abc'), isNull);
  });

  test('a set keeps one picture, the last one written', () async {
    await posters.write('gig', 'old', _old);
    await posters.write('gig', 'new', _new);
    await posters.write('other', 'old', _old);

    expect(await posters.read('gig', 'old'), isNull);
    expect(await posters.read('gig', 'new'), _new);
    expect(
      await posters.kept(),
      unorderedEquals([
        (setId: 'gig', digest: 'new'),
        (setId: 'other', digest: 'old'),
      ]),
    );
    expect(
      directory.listSync().map((entry) => entry.uri.pathSegments.last),
      isNot(contains(endsWith('.writing'))),
    );
  });

  test('forgotten, the pictures of a set are gone and no others', () async {
    await posters.write('gig', 'abc', _old);
    await posters.write('other', 'abc', _old);

    await posters.remove('gig');
    await posters.remove('nothing');

    expect(await posters.kept(), [(setId: 'other', digest: 'abc')]);

    await posters.clear();
    expect(directory.listSync(), isEmpty);
  });

  test('a set id that is not a file name stays in the directory', () async {
    await posters.write('../escape', 'abc', _old);

    expect(await posters.read('../escape', 'abc'), _old);
    expect(directory.listSync(), hasLength(1));
    expect(await posters.kept(), [(setId: '../escape', digest: 'abc')]);
  });
}
