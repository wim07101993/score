import 'package:behaviour/behaviour.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/behaviours/get_music_xml.dart';
import 'package:score/features/scores/behaviours/save_score_metadata.dart';
import 'package:score/features/scores/models/creators.dart';
import 'package:score/features/scores/models/movement.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_metadata.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/scores/widgets/score_detail/score_metadata_editor.dart';
import 'package:score/storage/databases.dart';
import 'package:score/storage/server_unreachable_exception.dart';

import '../../../test_api.dart';

/// Writing what a score says about itself, without a server: what would have
/// been sent is kept, and what the server would have answered is made up.
class _Save(Databases databases) extends SaveScoreMetadata {
  this
    : super(
        logger: Logger('test'),
        api: ScoresApi(clientFactory: testClientFactory()),
        db: ScoresDatabase(client: databases.data),
        cacheMusicXml: CacheMusicXml(files: InMemoryScoreDocuments()),
      );

  final List<ScoreMetadata> written = [];

  /// What each write in [written] said it started from.
  final List<ScoreMetadata> writtenFrom = [];

  Object? failWith;

  @override
  Future<Score> action(
    SaveScoreMetadataParams input,
    BehaviourTrack? track,
  ) async {
    if (failWith case final failure?) {
      throw failure;
    }
    written.add(input.metadata);
    writtenFrom.add(input.before);
    return _score;
  }
}

final _score = Score(
  id: 'schumann',
  lastChangedAt: DateTime.utc(2026),
  work: const Work(title: 'Liederkreis', number: 'Op. 39'),
  creators: const Creators(
    composers: ['Robert Schumann'],
    lyricists: ['Joseph von Eichendorff'],
  ),
  languages: ['de'],
  instruments: ['voice.vocals', 'keyboard.piano'],
  tags: ['lied', 'romantic'],
);

/// What [_score] says, with what a case changes about it.
ScoreMetadata _schumann({
  String workTitle = 'Liederkreis',
  String movementTitle = '',
  List<String> composers = const ['Robert Schumann'],
  List<String> languages = const ['de'],
  List<String> tags = const ['lied', 'romantic'],
  String copyright = '',
  String genre = '',
}) => ScoreMetadata(
  workTitle: workTitle,
  workNumber: 'Op. 39',
  movementTitle: movementTitle,
  composers: composers,
  lyricists: const ['Joseph von Eichendorff'],
  languages: languages,
  tags: tags,
  copyright: copyright,
  genre: genre,
);

/// [_score], with a copyright.
Score _withCopyright(String copyright) => Score(
  id: _score.id,
  lastChangedAt: _score.lastChangedAt,
  work: _score.work,
  creators: _score.creators,
  languages: _score.languages,
  instruments: _score.instruments,
  tags: _score.tags,
  copyright: copyright,
);

/// [_score], with a genre.
Score _withGenre(String genre) => Score(
  id: _score.id,
  lastChangedAt: _score.lastChangedAt,
  work: _score.work,
  creators: _score.creators,
  languages: _score.languages,
  instruments: _score.instruments,
  tags: _score.tags,
  genre: genre,
);

const _wait = Duration(seconds: 1);

Finder _field(String label) => find.widgetWithText(TextField, label);

void main() {
  late _Save save;
  late int done;

  setUp(() async {
    // Its own for every case: a write a case left on its way is not this one's.
    final fake = save = _Save(await Databases.inMemory());
    done = 0;
    GetIt.I.pushNewScope();
    GetIt.I.registerFactory<SaveScoreMetadata>(() => fake);
  });
  tearDown(() => GetIt.I.popScope());

  Future<void> pumpEditor(WidgetTester tester, Score score) {
    tester.view
      ..physicalSize = const Size(440, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                ScoreMetadataEditor(
                  key: const ValueKey('editor'),
                  score: score,
                  onDone: () => done++,
                ),
                const TextField(key: Key('elsewhere')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> leaveTheField(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('elsewhere')));
    await tester.pump();
  }

  testWidgets('shows what the score says, and what it cannot change', (
    tester,
  ) async {
    await pumpEditor(tester, _score);

    expect(find.text('Liederkreis'), findsOneWidget);
    expect(find.text('Op. 39'), findsOneWidget);
    expect(find.text('Robert Schumann'), findsOneWidget);
    expect(find.text('Joseph von Eichendorff'), findsOneWidget);
    expect(find.text('lied'), findsOneWidget);
    expect(find.text('de'), findsOneWidget);
    expect(
      find.textContaining('Written for vocals, piano.'),
      findsOneWidget,
    );
  });

  testWidgets('writes a title once it has been typed, not per keystroke', (
    tester,
  ) async {
    await pumpEditor(tester, _score);

    await tester.enterText(_field('Work title'), 'Liederkreis');
    await tester.enterText(_field('Work title'), 'Liederkreis II');
    await tester.pump(_wait);
    expect(save.written, isEmpty, reason: 'nothing is written while typing');

    await leaveTheField(tester);
    expect(find.text('Saving…'), findsOneWidget);
    await tester.pump(_wait);

    expect(save.written, [
      _schumann(workTitle: 'Liederkreis II'),
    ]);
    expect(find.text('Saved, in the score file too.'), findsOneWidget);
  });

  testWidgets('starts each write from what the one before it wrote', (
    tester,
  ) async {
    // The server only writes what differs from where a write started, so a
    // second write has to start from the first: started from the score as it
    // was opened, it would undo what the first one wrote.
    await pumpEditor(tester, _score);

    await tester.enterText(_field('Work title'), 'Liederkreis II');
    await leaveTheField(tester);
    await tester.pump(_wait);
    await tester.enterText(_field('Movement title'), 'In der Fremde');
    await leaveTheField(tester);
    await tester.pump(_wait);

    expect(save.written, [
      _schumann(workTitle: 'Liederkreis II'),
      _schumann(workTitle: 'Liederkreis II', movementTitle: 'In der Fremde'),
    ]);
    expect(save.writtenFrom, [
      _schumann(),
      _schumann(workTitle: 'Liederkreis II'),
    ]);
  });

  testWidgets('leaves a field that changed nothing without writing', (
    tester,
  ) async {
    await pumpEditor(tester, _score);

    await tester.enterText(_field('Work number'), ' Op. 39 ');
    await leaveTheField(tester);
    await tester.pump(_wait);

    expect(save.written, isEmpty);
  });

  testWidgets('adds and takes out names, quickly, in one write', (
    tester,
  ) async {
    await pumpEditor(tester, _score);

    await tester.enterText(_field('Add a composer'), '  Clara Schumann ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.enterText(_field('Add a composer'), 'Robert Schumann');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.tap(find.byTooltip('Take romantic out'));
    await tester.pump();
    expect(find.text('Clara Schumann'), findsOneWidget);
    expect(find.text('romantic'), findsNothing);

    await tester.pump(_wait);

    expect(save.written, [
      _schumann(
        composers: ['Robert Schumann', 'Clara Schumann'],
        tags: ['lied'],
      ),
    ]);
  });

  testWidgets(
    'keeps what was typed when the server cannot be reached, and tries again',
    (tester) async {
      save.failWith = const ServerUnreachableException();
      await pumpEditor(tester, _score);

      await tester.enterText(_field('Movement title'), 'In der Fremde');
      await leaveTheField(tester);
      await tester.pump(_wait);

      expect(
        find.textContaining('Not saved: The server cannot be reached'),
        findsOneWidget,
      );
      expect(find.text('In der Fremde'), findsOneWidget);
      expect(save.written, isEmpty);

      save.failWith = null;
      await tester.tap(find.text('Try again'));
      await tester.pump(_wait);

      expect(save.written, [
        _schumann(movementTitle: 'In der Fremde'),
      ]);
      expect(find.text('Try again'), findsNothing);
      expect(find.text('Saved, in the score file too.'), findsOneWidget);
    },
  );

  testWidgets('shows what a sync brings in, without typing over the editor', (
    tester,
  ) async {
    await pumpEditor(tester, _score);

    final corrected = Score(
      id: _score.id,
      lastChangedAt: DateTime.utc(2026, 2),
      work: const Work(title: 'Liederkreis (Eichendorff)', number: 'Op. 39'),
      creators: _score.creators,
      tags: _score.tags,
    );
    await pumpEditor(tester, corrected);
    expect(find.text('Liederkreis (Eichendorff)'), findsOneWidget);

    await tester.enterText(_field('Movement number'), '1');
    final again = Score(
      id: _score.id,
      lastChangedAt: DateTime.utc(2026, 3),
      work: const Work(title: 'Liederkreis', number: 'Opus 39'),
      movement: const Movement(number: '7'),
      creators: _score.creators,
      tags: _score.tags,
    );
    await pumpEditor(tester, again);
    expect(find.text('Opus 39'), findsOneWidget);
    expect(find.text('1'), findsOneWidget, reason: 'what is being typed stays');

    await leaveTheField(tester);
    await tester.pump(_wait);

    // What came in for the other fields is not written back over.
    expect(save.written, [
      const ScoreMetadata(
        workTitle: 'Liederkreis',
        workNumber: 'Opus 39',
        movementNumber: '1',
        composers: ['Robert Schumann'],
        lyricists: ['Joseph von Eichendorff'],
        tags: ['lied', 'romantic'],
      ),
    ]);
  });

  testWidgets('does not take out what came in while a write was waiting', (
    tester,
  ) async {
    // The server takes out what a write leaves out of where it started, so a
    // write queued before something came in has to say what came in too.
    await pumpEditor(tester, _score);

    await tester.enterText(_field('Movement title'), 'In der Fremde');
    await leaveTheField(tester);
    final corrected = Score(
      id: _score.id,
      lastChangedAt: DateTime.utc(2026, 2),
      work: _score.work,
      creators: const Creators(
        composers: ['Robert Schumann'],
        lyricists: ['Joseph von Eichendorff', 'Clara Schumann'],
      ),
      tags: _score.tags,
    );
    await pumpEditor(tester, corrected);
    expect(save.written, isEmpty, reason: 'the write is still waiting');

    await tester.pump(_wait);

    final cameIn = ScoreMetadata.ofScore(corrected);
    expect(save.writtenFrom, [cameIn]);
    expect(save.written, [
      ScoreMetadata(
        workTitle: cameIn.workTitle,
        workNumber: cameIn.workNumber,
        movementTitle: 'In der Fremde',
        composers: cameIn.composers,
        lyricists: cameIn.lyricists,
        tags: cameIn.tags,
      ),
    ]);
  });

  testWidgets('is done once what is still waiting has been written', (
    tester,
  ) async {
    await pumpEditor(tester, _score);

    await tester.enterText(_field('Add a tag'), 'kerst');
    await tester.tap(find.text('Done'));
    // The focus moves, what was typed lands, and it is written at once
    // rather than once the moment is up.
    await tester.pump();
    await tester.pump(Duration.zero);
    await tester.pump();

    expect(save.written, [
      _schumann(tags: ['lied', 'romantic', 'kerst']),
    ]);
    expect(done, 1);
  });

  testWidgets('is done at once when nothing changed', (tester) async {
    await pumpEditor(tester, _score);

    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.pump(Duration.zero);

    expect(save.written, isEmpty);
    expect(done, 1);
  });

  group('genre', () {
    testWidgets('is shown, and written trimmed once the field is left', (
      tester,
    ) async {
      await pumpEditor(tester, _withGenre('Lied'));
      expect(find.text('Lied'), findsOneWidget);

      await tester.enterText(_field('Genre'), ' Art song ');
      await leaveTheField(tester);
      await tester.pump(_wait);

      expect(save.written, [_schumann(genre: 'Art song')]);
      expect(save.writtenFrom, [_schumann(genre: 'Lied')]);
    });

    testWidgets('that is cleared is written as none', (tester) async {
      await pumpEditor(tester, _withGenre('Lied'));

      await tester.enterText(_field('Genre'), ' ');
      await leaveTheField(tester);
      await tester.pump(_wait);

      expect(save.written, [_schumann()]);
    });

    testWidgets('a sync brings in is shown when the field is untouched', (
      tester,
    ) async {
      await pumpEditor(tester, _score);

      await pumpEditor(tester, _withGenre('Lied'));

      expect(find.text('Lied'), findsOneWidget);
    });
  });

  group('languages', () {
    testWidgets('are added and taken out', (tester) async {
      await pumpEditor(tester, _score);

      await tester.enterText(_field('Add a language code, such as nl'), ' nl ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.tap(find.byTooltip('Take de out'));
      await tester.pump(_wait);

      expect(save.written, [
        _schumann(languages: ['nl']),
      ]);
      expect(save.writtenFrom, [_schumann()]);
    });

    testWidgets('that are not a code are not added, and say why', (
      tester,
    ) async {
      await pumpEditor(tester, _score);
      final field = _field('Add a language code, such as nl');
      final error = find.textContaining('Use the code of the language');

      await tester.enterText(field, 'Dutch');
      await leaveTheField(tester);
      await tester.pump(_wait);

      expect(error, findsOneWidget);
      expect(find.text('Dutch'), findsOneWidget, reason: 'it can be corrected');
      expect(save.written, isEmpty);

      await tester.enterText(field, 'nl');
      await leaveTheField(tester);
      await tester.pump(_wait);

      expect(error, findsNothing);
      expect(save.written, [
        _schumann(languages: ['de', 'nl']),
      ]);
    });

    testWidgets('a sync brings in are shown', (tester) async {
      await pumpEditor(tester, _score);

      await pumpEditor(
        tester,
        Score(
          id: _score.id,
          lastChangedAt: DateTime.utc(2026, 2),
          work: _score.work,
          creators: _score.creators,
          languages: ['fr'],
          tags: _score.tags,
        ),
      );

      expect(find.text('fr'), findsOneWidget);
      expect(find.text('de'), findsNothing);
    });
  });

  group('copyright', () {
    testWidgets('is shown, and written tidied once the field is left', (
      tester,
    ) async {
      await pumpEditor(tester, _withCopyright('Public domain'));
      expect(find.text('Public domain'), findsOneWidget);

      await tester.enterText(
        _field('Copyright'),
        '  © 1958 Peer International \n\n Words © 1960 ',
      );
      await tester.pump(_wait);
      expect(save.written, isEmpty, reason: 'nothing is written while typing');

      await leaveTheField(tester);
      await tester.pump(_wait);

      expect(save.written, [
        _schumann(copyright: '© 1958 Peer International\nWords © 1960'),
      ]);
    });

    testWidgets('is written once typed where there was none', (
      tester,
    ) async {
      await pumpEditor(tester, _score);

      await tester.enterText(_field('Copyright'), 'Public domain');
      await leaveTheField(tester);
      await tester.pump(_wait);

      expect(save.written, [_schumann(copyright: 'Public domain')]);
    });

    testWidgets('that is cleared is written as none', (tester) async {
      await pumpEditor(tester, _withCopyright('Public domain'));

      await tester.enterText(_field('Copyright'), ' \n ');
      await leaveTheField(tester);
      await tester.pump(_wait);

      expect(save.written, [_schumann()]);
    });

    testWidgets('a sync brings in is shown when the field is untouched', (
      tester,
    ) async {
      await pumpEditor(tester, _score);

      await pumpEditor(tester, _withCopyright('© 1958 Peer International'));

      expect(find.text('© 1958 Peer International'), findsOneWidget);
    });
  });
}
