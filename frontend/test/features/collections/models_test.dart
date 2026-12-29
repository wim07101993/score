import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/scores/models/score_view_settings.dart';

void main() {
  group('a piece of a collection', () {
    test('is called by the title of its score', () {
      const entry = CollectionEntry(id: 'e1', scoreId: 'score-1');

      expect(entry.nameWith((_) => 'Blue Bossa'), 'Blue Bossa');
      expect(entry.nameWith((_) => null), 'Not on this device yet');
    });

    test('is called what the collection calls it, when it does', () {
      const entry = CollectionEntry(
        id: 'e1',
        scoreId: 'score-1',
        title: ' Les feuilles mortes ',
      );

      expect(entry.nameWith((_) => 'Autumn Leaves'), 'Les feuilles mortes');
      expect(entry.nameWith((_) => null), 'Les feuilles mortes');
      expect(
        entry.copyWith(title: ' ').nameWith((_) => 'Autumn Leaves'),
        'Autumn Leaves',
      );
    });

    test('kept on this device from before it needed a score is left out', () {
      final back = Collection.fromJson({
        'id': 'c1',
        'entries': [
          {'id': 'e1', 'score_id': 'score-1'},
          {'id': 'e2', 'score_id': null, 'description': 'page 62'},
          {'id': 'e3', 'score_id': 'null', 'description': 'page 64'},
        ],
      });

      expect(back.entries.map((entry) => entry.id), ['e1']);
    });
  });

  group('a collection kept on this device', () {
    test('comes back as it was', () {
      final collection = Collection(
        id: 'c1',
        title: 'The Real Book, vol. 1',
        description: 'what the band can be asked for',
        entries: [
          CollectionEntry(
            id: 'e1',
            scoreId: 'score-1',
            title: 'Les feuilles mortes',
            description: 'the arrangement we do',
            transposition: -2,
            view: ScoreViewSettings(
              transposition: 5,
              hiddenParts: const ['P2'],
              zoom: 1.5,
            ),
          ),
        ],
        sharedWith: const ['bas@example.com'],
        isOwner: true,
        canEdit: true,
        lastChangedAt: DateTime.utc(2026, 9, 1, 12),
      );

      final stored = jsonDecode(jsonEncode(collection.toJson()));
      final back = Collection.fromJson(
        (stored as Map).cast<String, Object?>(),
      );

      expect(back.title, 'The Real Book, vol. 1');
      expect(back.description, 'what the band can be asked for');
      expect(back.sharedWith, ['bas@example.com']);
      expect(back.lastChangedAt, DateTime.utc(2026, 9, 1, 12));
      final scanned = back.entries.first;
      expect(scanned.scoreId, 'score-1');
      expect(scanned.transposition, -2);
      expect(scanned.view.transposition, 5);
      expect(scanned.view.hiddenParts, ['P2']);
      expect(scanned.view.zoom, 1.5);
    });
  });

  group('how big a player draws a piece', () {
    ScoreViewSettings zoomedTo(double zoom) => ScoreViewSettings(
      transposition: 0,
      hiddenParts: const [],
      zoom: zoom,
    );

    test('is held to what the API takes', () {
      expect(zoomedTo(0.1).zoom, ScoreViewSettings.minZoom);
      expect(zoomedTo(10).zoom, ScoreViewSettings.maxZoom);
      expect(zoomedTo(1.5).zoom, 1.5);
    });

    test('is read back when it is a whole number', () {
      expect(ScoreViewSettings.fromJson({'zoom': 2}).zoom, 2);
    });

    test('is the size it is written at when nothing sensible was said', () {
      expect(ScoreViewSettings.fromJson({'zoom': null}).zoom, 1);
      expect(ScoreViewSettings.fromJson({'zoom': 'big'}).zoom, 1);
    });
  });

  group('the order a collection is read in', () {
    String? titleOf(String scoreId) => const {
      'a': 'Autumn Leaves',
      'b': 'Blue Monk',
      'c': 'Anthropology',
      'd': 'bebop',
      'e': 'Autumn',
      'x': 'page 12',
      'y': 'page 12',
    }[scoreId];

    test('is by the title of each piece', () {
      const entries = [
        CollectionEntry(id: '1', scoreId: 'b'),
        CollectionEntry(id: '2', scoreId: 'c'),
        CollectionEntry(id: '3', scoreId: 'a'),
      ];

      final byTitle = CollectionEntry.sortByTitle(entries, titleOf);

      expect([for (final entry in byTitle) entry.id], ['2', '3', '1']);
    });

    test('is by the title a piece has in the collection', () {
      const entries = [
        CollectionEntry(id: '1', scoreId: 'a', title: 'Les feuilles mortes'),
        CollectionEntry(id: '2', scoreId: 'b'),
      ];

      final byTitle = CollectionEntry.sortByTitle(entries, titleOf);

      expect([for (final entry in byTitle) entry.id], ['2', '1']);
    });

    test('can be by the title of the score, whatever a piece is called', () {
      const entries = [
        CollectionEntry(id: '1', scoreId: 'b'),
        CollectionEntry(id: '2', scoreId: 'a', title: 'Les feuilles mortes'),
      ];

      final byScoreTitle = CollectionEntry.sortByScoreTitle(entries, titleOf);

      expect([for (final entry in byScoreTitle) entry.id], ['2', '1']);
      expect(byScoreTitle.first.title, 'Les feuilles mortes');
    });

    test('does not care about accents', () {
      const entries = [
        CollectionEntry(id: '1', scoreId: 'x', title: 'Zomer'),
        CollectionEntry(id: '2', scoreId: 'y', title: 'Été'),
      ];

      final byTitle = CollectionEntry.sortByTitle(entries, titleOf);

      expect([for (final entry in byTitle) entry.id], ['2', '1']);
    });

    test('does not care about case', () {
      const entries = [
        CollectionEntry(id: '1', scoreId: 'd'),
        CollectionEntry(id: '2', scoreId: 'e'),
      ];

      final byTitle = CollectionEntry.sortByTitle(entries, titleOf);

      expect([for (final entry in byTitle) entry.id], ['2', '1']);
    });

    test('keeps two pieces with the same name in the same order', () {
      const entries = [
        CollectionEntry(id: 'z', scoreId: 'x'),
        CollectionEntry(id: 'y', scoreId: 'y'),
      ];

      expect(
        [
          for (final entry in CollectionEntry.sortByTitle(entries, titleOf))
            entry.id,
        ],
        ['y', 'z'],
      );
      expect(
        [
          for (final entry in CollectionEntry.sortByTitle(
            entries.reversed,
            titleOf,
          ))
            entry.id,
        ],
        ['y', 'z'],
      );
    });
  });

  test('what the group plays and what the player reads are added together', () {
    final entry = CollectionEntry(
      id: 'e1',
      scoreId: 'score-1',
      transposition: 10,
      view: ScoreViewSettings(
        transposition: 10,
        hiddenParts: const [],
        zoom: 1,
      ),
    );

    expect(entry.combinedTransposition, 12, reason: 'as far as it goes');
  });

  group('whether a collection has a cover', () {
    test('is kept on this device with the collection', () {
      final collection = Collection(
        id: 'c1',
        title: 'The Real Book',
        description: '',
        entries: const [],
        sharedWith: const [],
        isOwner: true,
        canEdit: true,
        lastChangedAt: DateTime.utc(2026, 9),
        hasCover: true,
      );

      final stored = jsonDecode(jsonEncode(collection.toJson()));
      final back = Collection.fromJson((stored as Map).cast<String, Object?>());

      expect(back.hasCover, isTrue);
      expect(
        back.copyWith(title: 'Another').hasCover,
        isTrue,
        reason: 'changing something else about it keeps the cover',
      );
    });

    test('is no for a collection that does not say', () {
      expect(Collection.fromJson({'id': 'c1'}).hasCover, isFalse);
    });
  });

  group('a cover kept on this device', () {
    final cover = CollectionCover(
      image: Uint8List.fromList(const [0xFF, 0xD8, 0xFF, 1, 2, 3]),
      etag: '"abc"',
      collectionLastChangedAt: DateTime.utc(2026, 9, 1, 12),
    );

    test('comes back as it was', () {
      final back = CollectionCover.fromBytes(cover.toBytes())!;

      expect(back.image, cover.image);
      expect(back.etag, '"abc"');
      expect(back.collectionLastChangedAt, DateTime.utc(2026, 9, 1, 12));
    });

    test('that cannot be read is not one', () {
      expect(CollectionCover.fromBytes(Uint8List(0)), isNull);
      expect(
        CollectionCover.fromBytes(Uint8List.fromList(const [0, 0, 0, 9, 1])),
        isNull,
      );
    });

    test(
      'is the one for the collection as long as it has not changed since',
      () {
        expect(cover.isCurrentFor(DateTime.utc(2026, 9, 1, 12)), isTrue);
        expect(cover.isCurrentFor(DateTime.utc(2026, 9)), isTrue);
        expect(cover.isCurrentFor(DateTime.utc(2026, 9, 2)), isFalse);
      },
    );

    test('is told apart by the bytes it starts with', () {
      expect(
        CollectionCover.mediaTypeOf(const [
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, //
        ]),
        CollectionCover.png,
      );
      expect(
        CollectionCover.mediaTypeOf(const [0xFF, 0xD8, 0xFF, 0xE0]),
        CollectionCover.jpeg,
      );
      expect(CollectionCover.mediaTypeOf('GIF89a'.codeUnits), isNull);
      expect(CollectionCover.mediaTypeOf(const []), isNull);
    });
  });

  group('searching the collections', () {
    Collection collection({
      String title = 'Friday at the Lamb',
      String description = '',
    }) => Collection(
      id: 'x',
      title: title,
      description: description,
      entries: const [],
      sharedWith: const [],
      isOwner: true,
      canEdit: true,
      lastChangedAt: DateTime.utc(2026),
    );

    test('finds a collection by a word of its title, whatever its case', () {
      expect(collection().matches('LAMB'), isTrue);
      expect(collection().matches('Sunday'), isFalse);
    });

    test('finds a collection by its description', () {
      expect(collection(description: 'the café gig').matches('cafe'), isTrue);
    });

    test('wants every word that is asked for', () {
      expect(collection().matches('friday lamb'), isTrue);
      expect(collection().matches('friday sunday'), isFalse);
    });

    test('finds every collection when nothing is asked for', () {
      expect(collection().matches('  '), isTrue);
    });

    test('finds an untitled collection by being untitled', () {
      expect(collection(title: '').matches('untitled'), isTrue);
    });
  });
}
