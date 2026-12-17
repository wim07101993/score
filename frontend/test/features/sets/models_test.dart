import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/set_posters.dart';

void main() {
  group('a song with no score', () {
    test('is stored and read back as having none', () {
      final entry = SetEntry.fromJson(
        const SetEntry(
          id: 'a',
          scoreId: null,
          description: '',
          transposition: 0,
        ).toJson(),
      );

      expect(entry.scoreId, isNull);
      expect(entry.toJson(), containsPair('score_id', null));
    });

    test('stored by an earlier version as the text null has none', () {
      expect(
        SetEntry.fromJson({'id': 'a', 'score_id': 'null'}).scoreId,
        isNull,
      );
      expect(
        SetEntry.fromJson({'id': 'a', 'score_id': ''}).scoreId,
        isNull,
      );
    });
  });

  test('a song with a score keeps it', () {
    final entry = SetEntry.fromJson(
      const SetEntry(
        id: 'a',
        scoreId: 'score-1',
        description: '',
        transposition: 0,
      ).toJson(),
    );

    expect(entry.scoreId, 'score-1');
  });

  test('a moment is written down as one, whatever zone reads it back', () {
    final at = DateTime(2026, 6, 1, 20);
    final set = ScoreSet(
      id: 's',
      title: '',
      description: '',
      entries: const [],
      sharedWith: const [],
      isOwner: true,
      lastChangedAt: at,
    );

    final json = set.toJson();
    final back = ScoreSet.fromJson(json);

    expect(json['last_changed_at'], endsWith('Z'));
    expect(back.lastChangedAt.isAtSameMomentAs(at), isTrue);
  });

  test('how big a player draws a song is part of how they read it', () {
    final view = ScoreViewSettings.fromJson(
      {
        'transposition': 2,
        'hidden_parts': ['P2'],
        'zoom': 2.5,
      },
    );

    expect(view.zoom, 2.5);
    expect(view.toJson(), containsPair('zoom', 2.5));
    expect(
      ScoreViewSettings.fromJson({'transposition': 0}).zoom,
      1,
      reason: 'a view that says nothing about its size is the written size',
    );
  });

  group('a poster', () {
    test('is stored with its set and read back', () {
      final set = ScoreSet.fromJson(
        ScoreSet(
          id: 's',
          title: '',
          description: '',
          entries: const [],
          sharedWith: const [],
          isOwner: true,
          hasPoster: true,
          lastChangedAt: DateTime.utc(2026),
        ).toJson(),
      );

      expect(set.hasPoster, isTrue);
      expect(set.copyWith(hasPoster: false).hasPoster, isFalse);
      expect(
        set.copyWith(title: 'Gig').hasPoster,
        isTrue,
        reason: 'changing something else about a set leaves its poster up',
      );
    });

    test('stored by a version without posters is none', () {
      expect(ScoreSet.fromJson({'id': 's'}).hasPoster, isFalse);
    });

    test('is told by what is in the file rather than what it is called', () {
      expect(posterMediaTypeOf([0xFF, 0xD8, 0xFF, 0xE0]), 'image/jpeg');
      expect(
        posterMediaTypeOf([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        'image/png',
      );
      expect(
        posterMediaTypeOf([
          ...'RIFF'.codeUnits,
          0,
          0,
          0,
          0,
          ...'WEBP'.codeUnits,
        ]),
        'image/webp',
      );
      expect(posterMediaTypeOf('GIF89a'.codeUnits), isNull);
      expect(posterMediaTypeOf(const []), isNull);
    });
  });

  test('a kept poster is found again by the name it was kept under', () {
    final poster = (
      setId: 'a set/with odd.characters',
      etag: '"an.etag", with odd characters',
      setLastChangedAt: DateTime.utc(2026, 7, 12, 21, 30, 0, 0, 123),
    );
    expect(keptPosterOfName(setPosterName(poster)), poster);
    expect(keptPosterOfName('something.else'), isNull);
    expect(keptPosterOfName('a.notanumber.b.poster'), isNull);
    expect(keptPosterOfName('a.1.%zz.poster'), isNull);
    expect(keptPosterOfName('a.1.%FF.poster'), isNull);
    expect(keptPosterOfName('${setPosterName(poster)}.writing'), isNull);
  });

  group('searching the sets', () {
    ScoreSet set({
      String title = 'Friday at the Lamb',
      String description = '',
    }) => ScoreSet(
      id: 'x',
      title: title,
      description: description,
      entries: const [],
      sharedWith: const [],
      isOwner: true,
      lastChangedAt: DateTime.utc(2026),
    );

    test('finds a set by a word of its title, whatever its case', () {
      expect(set().matches('LAMB'), isTrue);
      expect(set().matches('Sunday'), isFalse);
    });

    test('finds a set by its description', () {
      expect(set(description: 'the café gig').matches('cafe'), isTrue);
    });

    test('wants every word that is asked for', () {
      expect(set().matches('friday lamb'), isTrue);
      expect(set().matches('friday sunday'), isFalse);
    });

    test('finds every set when nothing is asked for', () {
      expect(set().matches('  '), isTrue);
    });

    test('finds an untitled set by being untitled', () {
      expect(set(title: '').matches('untitled'), isTrue);
    });
  });
}
