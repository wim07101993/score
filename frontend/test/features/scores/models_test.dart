import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/scores/models/creators.dart';
import 'package:score/features/scores/models/movement.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_metadata.dart';
import 'package:score/features/scores/models/work.dart';

void main() {
  group('what a score can be found by', () {
    test('an instrument is found by the name the list shows for it', () {
      final score = Score(
        id: 'abc',
        instruments: ['keyboard.piano', 'wind.reed.clarinet'],
        lastChangedAt: Score.defaultLastChangedAt,
      );

      expect(score.searchText, contains('piano'));
      expect(score.searchText, contains('clarinet'));
    });

    test('the code it was written with still finds it', () {
      final score = Score(
        id: 'abc',
        instruments: ['keyboard.piano'],
        lastChangedAt: Score.defaultLastChangedAt,
      );

      expect(score.searchText, contains('keyboard.piano'));
    });

    test('an instrument with no name of its own is kept as written', () {
      final score = Score(
        id: 'abc',
        instruments: ['metal.bells.agogo'],
        lastChangedAt: Score.defaultLastChangedAt,
      );

      expect(score.searchText, contains('metal.bells.agogo'));
    });

    test(
      'the title, the people, the genres and the tags are in there as well',
      () {
        final score = Score(
          id: 'abc',
          work: const Work(title: 'Kind of Blue'),
          creators: const Creators(composers: ['Miles Davis']),
          tags: ['jazz'],
          genres: ['Bop', 'Modal'],
          lastChangedAt: Score.defaultLastChangedAt,
        );

        expect(score.searchText, contains('kind of blue'));
        expect(score.searchText, contains('miles davis'));
        expect(score.searchText, contains('jazz'));
        expect(score.searchText, contains('bop'));
        expect(score.searchText, contains('modal'));
      },
    );
  });

  group('looking for a score', () {
    final score = Score(
      id: 'abc',
      work: const Work(title: 'Après un rêve'),
      creators: const Creators(composers: ['Gabriel Fauré']),
      lastChangedAt: Score.defaultLastChangedAt,
    );

    test('finds it without the accents', () {
      expect(score.matches('apres'), isTrue);
      expect(score.matches('faure'), isTrue);
    });

    test('finds it with the accents too', () {
      expect(score.matches('APRÈS'), isTrue);
    });

    test('finds every word anywhere, in any order', () {
      expect(score.matches('faure reve'), isTrue);
      expect(score.matches('  rêve   gabriel '), isTrue);
    });

    test('does not find it when one of the words is not there', () {
      expect(score.matches('faure ravel'), isFalse);
    });

    test('an empty search finds everything', () {
      expect(score.matches(''), isTrue);
      expect(score.matches('   '), isTrue);
    });
  });

  group('the document a device holds', () {
    test('is up to date when it was fetched at the latest change', () {
      final score = Score(
        id: 'abc',
        lastChangedAt: DateTime.utc(2026, 6),
        fileLastChangedAt: DateTime.utc(2026, 6),
      );
      expect(score.fileIsUpToDate, isTrue);
    });

    test('is not once the score changed after it was fetched', () {
      final score = Score(
        id: 'abc',
        lastChangedAt: DateTime.utc(2026, 6),
        fileLastChangedAt: DateTime.utc(2026, 5),
      );
      expect(score.fileIsUpToDate, isFalse);
    });

    test('is not when nobody knows when it was fetched', () {
      final score = Score(id: 'abc', lastChangedAt: DateTime.utc(2026, 6));
      expect(score.fileIsUpToDate, isFalse);
    });

    test('is remembered with the score, and kept through a sync', () {
      final stored = Score.fromJson(
        Score(
          id: 'abc',
          lastChangedAt: DateTime.utc(2026, 6),
          fileLastChangedAt: DateTime.utc(2026, 6),
        ).toJson(),
      );
      expect(stored.fileLastChangedAt, DateTime.utc(2026, 6));

      final synced = Score(
        id: 'abc',
        lastChangedAt: DateTime.utc(2026, 7),
      ).copyLocalOnlyFields(stored);
      expect(synced.fileLastChangedAt, DateTime.utc(2026, 6));
      expect(synced.fileIsUpToDate, isFalse);
    });
  });

  group('the copyright of a score', () {
    test('is remembered with the score', () {
      final stored = Score.fromJson(
        Score(
          id: 'abc',
          lastChangedAt: DateTime.utc(2026),
          copyright: '© 1878 Hamelle\nWords © 1878',
        ).toJson(),
      );
      expect(stored.copyright, '© 1878 Hamelle\nWords © 1878');
      expect(stored.copyWith().copyright, '© 1878 Hamelle\nWords © 1878');
    });

    test('of a score stored before there was one is none', () {
      final json = Score(id: 'abc', lastChangedAt: DateTime.utc(2026)).toJson()
        ..remove('copyright');
      expect(Score.fromJson(json).copyright, '');
    });

    test('is in lines, each trimmed, without the blank ones', () {
      expect(copyrightLines(' © 1878 Hamelle \n\n  Words © 1878\n '), [
        '© 1878 Hamelle',
        'Words © 1878',
      ]);
      expect(copyrightLines(''), isEmpty);
    });

    test('is part of what an editor says about the score', () {
      final score = Score(
        id: 'abc',
        lastChangedAt: DateTime.utc(2026),
        copyright: '© 1878 Hamelle',
      );
      expect(ScoreMetadata.ofScore(score).copyright, '© 1878 Hamelle');
      expect(
        ScoreMetadata.ofScore(score) == const ScoreMetadata(),
        isFalse,
      );
    });
  });

  group('the genres of a score', () {
    final score = Score(
      id: 'abc',
      lastChangedAt: DateTime.utc(2026),
      genres: ['Lied', 'Romantic'],
    );

    test('is remembered with the score', () {
      final stored = Score.fromJson(score.toJson());
      expect(stored.genres, ['Lied', 'Romantic']);
      expect(stored.copyWith().genres, ['Lied', 'Romantic']);
    });

    test('of a score stored before there were any are none', () {
      expect(Score.fromJson(score.toJson()..remove('genres')).genres, isEmpty);
    });

    test('is part of what an editor says about the score', () {
      expect(
        ScoreMetadata.ofScore(score),
        const ScoreMetadata(genres: ['Lied', 'Romantic']),
      );
      expect(ScoreMetadata.ofScore(score) == const ScoreMetadata(), isFalse);
    });
  });

  group('what an editor says about a score', () {
    final score = Score(
      id: 'abc',
      lastChangedAt: DateTime.utc(2026),
      work: const Work(title: 'Liederkreis', number: 'Op. 39'),
      movement: const Movement(title: 'In der Fremde', number: '1'),
      creators: const Creators(
        composers: ['Robert Schumann'],
        lyricists: ['Joseph von Eichendorff'],
      ),
      languages: ['de'],
      instruments: ['voice.vocals'],
      tags: ['lied'],
    );

    test('is read off the score, leaving out what the music says', () {
      expect(
        ScoreMetadata.ofScore(score),
        const ScoreMetadata(
          workTitle: 'Liederkreis',
          workNumber: 'Op. 39',
          movementTitle: 'In der Fremde',
          movementNumber: '1',
          composers: ['Robert Schumann'],
          lyricists: ['Joseph von Eichendorff'],
          languages: ['de'],
          tags: ['lied'],
        ),
      );
    });

    test('is the same when it says the same, and differs when it does not', () {
      final read = ScoreMetadata.ofScore(score);
      expect(read == ScoreMetadata.ofScore(score), isTrue);
      expect(read.hashCode, ScoreMetadata.ofScore(score).hashCode);
      expect(
        read ==
            const ScoreMetadata(
              workTitle: 'Liederkreis',
              workNumber: 'Op. 39',
              movementTitle: 'In der Fremde',
              movementNumber: '1',
              composers: ['Robert Schumann'],
              lyricists: ['Joseph von Eichendorff'],
              languages: ['de'],
              tags: ['lied', 'romantic'],
            ),
        isFalse,
      );
    });

    test('differs when the languages do', () {
      expect(
        const ScoreMetadata(languages: ['de']) ==
            const ScoreMetadata(languages: ['nl']),
        isFalse,
      );
    });

    test('names a language by its code', () {
      for (final code in ['nl', 'grc', 'pt-BR', 'zh-Hant-TW']) {
        expect(isLanguageCode(code), isTrue, reason: code);
      }
      for (final text in ['', 'n', 'Dutch', 'nl_BE', 'nl-', 'Old Norse']) {
        expect(isLanguageCode(text), isFalse, reason: text);
      }
    });

    test('of a score that names nothing is empty', () {
      expect(
        ScoreMetadata.ofScore(
          Score(id: 'abc', lastChangedAt: DateTime.utc(2026)),
        ),
        const ScoreMetadata(),
      );
    });
  });
}
