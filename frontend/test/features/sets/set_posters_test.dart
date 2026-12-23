@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/set_posters_io.dart';

final _old = Uint8List.fromList([1, 2, 3]);
final _new = Uint8List.fromList([4, 5, 6]);
final _monday = DateTime.utc(2026, 7, 6);
final _tuesday = DateTime.utc(2026, 7, 7);

KeptPoster _poster(String setId, String etag, [DateTime? at]) =>
    (setId: setId, etag: etag, setLastChangedAt: at ?? _monday);

void main() {
  late Directory directory;
  late FileSetPosters posters;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('set_posters');
    addTearDown(() => directory.delete(recursive: true));
    posters = FileSetPosters(directory: directory);
  });

  test('a picture that is kept is read back by its set', () async {
    await posters.write(_poster('gig', '"abc"'), _old);

    expect(await posters.read('gig'), _old);
    expect(await posters.read('another gig'), isNull);
    expect(await posters.kept(), [_poster('gig', '"abc"')]);
  });

  test('a set keeps one picture, the last one written', () async {
    await posters.write(_poster('gig', '"old"'), _old);
    await posters.write(_poster('gig', '"new"', _tuesday), _new);
    await posters.write(_poster('other', '"old"'), _old);

    expect(await posters.read('gig'), _new);
    expect(
      await posters.kept(),
      unorderedEquals([
        _poster('gig', '"new"', _tuesday),
        _poster('other', '"old"'),
      ]),
    );
    expect(
      directory.listSync().map((entry) => entry.uri.pathSegments.last),
      isNot(contains(endsWith('.writing'))),
    );
  });

  test('the same picture written again for the set is kept', () async {
    await posters.write(_poster('gig', '"abc"'), _old);
    await posters.write(_poster('gig', '"abc"'), _old);

    expect(await posters.read('gig'), _old);
    expect(directory.listSync(), hasLength(1));
  });

  test('a confirmed picture is kept against the new moment', () async {
    await posters.write(_poster('gig', '"abc"'), _old);

    await posters.confirm('gig', _tuesday);
    await posters.confirm('nothing kept', _tuesday);

    expect(await posters.kept(), [_poster('gig', '"abc"', _tuesday)]);
    expect(await posters.read('gig'), _old);

    await posters.confirm('gig', _tuesday);
    expect(await posters.kept(), [_poster('gig', '"abc"', _tuesday)]);
  });

  test('forgotten, the picture of a set is gone and no others', () async {
    await posters.write(_poster('gig', '"abc"'), _old);
    await posters.write(_poster('other', '"abc"'), _old);

    await posters.remove('gig');
    await posters.remove('nothing');

    expect(await posters.kept(), [_poster('other', '"abc"')]);

    await posters.clear();
    expect(directory.listSync(), isEmpty);
  });

  test(
    'a set id or tag that is not a file name stays in the directory',
    () async {
      await posters.write(_poster('../escape', '"../../up"'), _old);

      expect(await posters.read('../escape'), _old);
      expect(directory.listSync(), hasLength(1));
      expect(await posters.kept(), [_poster('../escape', '"../../up"')]);
    },
  );
}
