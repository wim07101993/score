@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/sets/storage/set_posters_web.dart';

void main() {
  test(
    'a picture that is kept is read back, replaced, confirmed, and forgotten',
    () async {
      final monday = DateTime.utc(2026, 7, 6);
      final tuesday = DateTime.utc(2026, 7, 7);
      final posters = await openSetPosters(
        server: Uri.parse('http://localhost:7001'),
      );
      await posters.remove('gig');

      expect(await posters.read('gig'), isNull);

      await posters.write((
        setId: 'gig',
        etag: '"old"',
        setLastChangedAt: monday,
      ), Uint8List.fromList([1, 2, 3]));
      await posters.write((
        setId: 'gig',
        etag: '"new"',
        setLastChangedAt: monday,
      ), Uint8List.fromList([4, 5, 6]));
      expect(await posters.read('gig'), [4, 5, 6]);
      expect(
        await (await openSetPosters(
          server: Uri.parse('http://localhost:7001'),
        )).read('gig'),
        [4, 5, 6],
      );

      await posters.confirm('gig', tuesday);
      expect(
        (await posters.kept()).where((kept) => kept.setId == 'gig'),
        [(setId: 'gig', etag: '"new"', setLastChangedAt: tuesday)],
      );
      expect(await posters.read('gig'), [4, 5, 6]);

      await posters.remove('gig');
      expect(await posters.read('gig'), isNull);
    },
  );
}
