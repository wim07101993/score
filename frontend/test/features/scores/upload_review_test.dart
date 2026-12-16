import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';
import 'package:score/features/scores/upload_review.dart';

import '../../test_uploads.dart';

Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('reads what every file will be listed as, one file at a time', () async {
    final gates = <String, Completer<void>>{};
    var reading = 0;
    var mostAtOnce = 0;
    PickedMusicXmlFile gated(String title) => PickedMusicXmlFile(
      name: '$title.musicxml',
      read: () async {
        reading++;
        mostAtOnce = reading > mostAtOnce ? reading : mostAtOnce;
        await (gates[title] = Completer<void>()).future;
        reading--;
        return scoreMusicXml(title: title, composer: 'Kosma');
      },
    );
    final review = UploadReview();
    addTearDown(review.dispose);

    review.add([
      gated('Autumn Leaves'),
      gated('Blue Bossa'),
      gated('Cherokee'),
    ]);
    await _settle();

    expect(gates.keys, ['Autumn Leaves'], reason: 'one file at a time');
    expect(review.files.map((file) => file.isRead), [false, false, false]);

    while (gates.values.any((gate) => !gate.isCompleted)) {
      for (final gate in gates.values.where((gate) => !gate.isCompleted)) {
        gate.complete();
      }
      await _settle();
    }

    expect(mostAtOnce, 1);
    expect(
      review.files.map((file) => file.listing?.title),
      ['Autumn Leaves', 'Blue Bossa', 'Cherokee'],
    );
    expect(review.files.first.listing!.creators.composers, ['Kosma']);
  });

  test('reads a file asked for while it is being read only once', () async {
    final gate = Completer<void>();
    var reads = 0;
    final review = UploadReview();
    addTearDown(review.dispose);
    review.add([
      PickedMusicXmlFile(
        name: 'autumn.musicxml',
        read: () async {
          reads++;
          await gate.future;
          return scoreMusicXml(title: 'Autumn Leaves');
        },
      ),
    ]);
    await _settle();

    final read = review.read(review.files.single);
    gate.complete();

    expect(await read, contains('Autumn Leaves'));
    expect(reads, 1);
  });

  test(
    'says why a file is not a score, and leaves it out of the upload',
    () async {
      final review = UploadReview();
      addTearDown(review.dispose);

      review.add([
        scoreFile('autumn.musicxml', title: 'Autumn Leaves'),
        notAScoreFile('cover.xml'),
        PickedMusicXmlFile(
          name: 'latin.xml',
          read: () async => throw const FormatException('written in EBCDIC'),
        ),
      ]);
      await _settle();

      expect(
        review.unreadable.map((file) => '${file.unreadable}'),
        [
          'FormatException: This file is not a MusicXML score.',
          'FormatException: written in EBCDIC',
        ],
      );
      expect(
        review.toUpload.map((file) => file.file.name),
        ['autumn.musicxml'],
      );

      review.dropUnreadable();
      expect(review.files.map((file) => file.file.name), ['autumn.musicxml']);
    },
  );

  test('takes a file picked twice from the same place once', () {
    final review = UploadReview();
    addTearDown(review.dispose);

    review
      ..add([
        scoreFile('a.musicxml', title: 'A', path: '/book/a.musicxml'),
        scoreFile('b.musicxml', title: 'B', path: '/book/b.musicxml'),
      ])
      ..add([
        scoreFile('a.musicxml', title: 'A', path: '/book/a.musicxml'),
        scoreFile('a.musicxml', title: 'A', path: '/other/a.musicxml'),
        // Without a path there is no telling: a browser picked it.
        scoreFile('b.musicxml', title: 'B'),
      ]);

    expect(
      review.files.map((file) => file.file.path),
      ['/book/a.musicxml', '/book/b.musicxml', '/other/a.musicxml', null],
    );
  });

  test(
    'hands over what is left to send once, and reads nothing after',
    () async {
      var reads = 0;
      PickedMusicXmlFile counted(String title) => PickedMusicXmlFile(
        name: '$title.musicxml',
        read: () async {
          reads++;
          return scoreMusicXml(title: title);
        },
      );
      final review = UploadReview();
      addTearDown(review.dispose);
      review.add([counted('A'), counted('B'), counted('C')]);
      review.drop(review.files[1]);

      final sent = review.submit();
      await _settle();

      expect(sent.map((file) => file.name), ['A.musicxml', 'C.musicxml']);
      expect(review.isEmpty, isTrue);
      expect(reads, lessThanOrEqualTo(1), reason: 'the first was on its way');
    },
  );
}
