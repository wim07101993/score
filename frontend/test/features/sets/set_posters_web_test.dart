@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/sets/storage/set_posters_web.dart';

void main() {
  test(
    'a picture that is kept is read back, replaced, and forgotten',
    () async {
      final posters = await openSetPosters();
      await posters.remove('gig');

      expect(await posters.read('gig', 'old'), isNull);

      await posters.write('gig', 'old', Uint8List.fromList([1, 2, 3]));
      await posters.write('gig', 'new', Uint8List.fromList([4, 5, 6]));
      expect(await posters.read('gig', 'old'), isNull);
      expect(await posters.read('gig', 'new'), [4, 5, 6]);
      expect(await (await openSetPosters()).read('gig', 'new'), [4, 5, 6]);
      expect(
        (await posters.kept()).where((kept) => kept.setId == 'gig'),
        [(setId: 'gig', digest: 'new')],
      );

      await posters.remove('gig');
      expect(await posters.read('gig', 'new'), isNull);
    },
  );
}
