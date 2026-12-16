@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/scores/storage/score_documents_web.dart';

void main() {
  test('a document that is written is read back, and forgotten', () async {
    final documents = await openScoreDocuments(
      server: Uri.parse('http://localhost:7001'),
    );
    await documents.remove('abc');

    expect(await documents.read('abc'), isNull);
    expect(await documents.read('abc'), isNull);

    await documents.write('abc', '<old/>');
    await documents.write('abc', '<new/>');
    expect(await documents.read('abc'), '<new/>');
    expect(await documents.read('abc'), isNotNull);

    expect(
      await (await openScoreDocuments(
        server: Uri.parse('http://localhost:7001'),
      )).read('abc'),
      '<new/>',
    );

    await documents.remove('abc');
    expect(await documents.read('abc'), isNull);
  });
}
