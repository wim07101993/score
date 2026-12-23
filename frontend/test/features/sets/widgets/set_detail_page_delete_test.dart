import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/router.dart';
import 'package:score/storage/api_exception.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';
import '../../../test_uploads.dart';

const _viewer = {
  'sub': 'bandleader',
  'roles': {'score_viewer': <String, dynamic>{}},
};

const _editor = {
  'sub': 'bandleader',
  'roles': {
    'score_viewer': <String, dynamic>{},
    'score_editor': <String, dynamic>{},
  },
};

const _titles = {
  'autumn-leaves': 'Autumn Leaves',
  'blue-bossa': 'Blue Bossa',
  'caravan': 'Caravan',
};

ScoreSet _gig({bool onlyOnPaper = false}) => ScoreSet(
  id: 'wedding',
  title: 'The Wedding',
  description: '',
  entries: [
    const SetEntry(
      id: 'first-dance',
      scoreId: null,
      description: 'First dance',
      transposition: 0,
    ),
    if (!onlyOnPaper)
      for (final scoreId in _titles.keys)
        SetEntry(
          id: 'entry-$scoreId',
          scoreId: scoreId,
          description: '',
          transposition: 0,
        ),
  ],
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: DateTime.utc(2026),
);

/// A server that keeps one set until it is deleted, and deletes the scores in
/// it when asked to, except the ones it was told are in a collection.
class _SetsApi(final ScoreSet gig) extends SetsApi {
  this : super(clientFactory: testClientFactory());

  bool deleted = false;

  /// Whether the scores were asked to go along.
  bool? withScores;

  bool refusesToDelete = false;

  final Set<String> inACollection = {};

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<SyncChanges<ScoreSet>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (
    changed: deleted ? const <ScoreSet>[] : [gig],
    deleted: deleted
        ? [DeletedEntity(id: gig.id, deletedAt: DateTime.utc(2026, 2))]
        : const <DeletedEntity>[],
  );

  @override
  Future<ScoreSet?> getSet(String setId) async => deleted ? null : gig;

  @override
  Future<FetchedPoster?> getPoster(String setId, {String? ifNoneMatch}) async =>
      null;

  void _refuseIfTold() {
    if (refusesToDelete) {
      throw ApiException(
        message: 'nothing answered',
        statusCode: null,
        problem: null,
      );
    }
  }

  @override
  Future<void> deleteSet(String setId) async {
    _refuseIfTold();
    deleted = true;
    withScores = false;
  }

  @override
  Future<({List<String> deleted, List<String> kept})> deleteSetWithItsScores(
    String setId,
  ) async {
    _refuseIfTold();
    deleted = true;
    withScores = true;
    final scoreIds = {for (final entry in gig.entries) ?entry.scoreId};
    return (
      deleted: [
        for (final id in scoreIds)
          if (!inACollection.contains(id)) id,
      ],
      kept: [
        for (final id in scoreIds)
          if (inACollection.contains(id)) id,
      ],
    );
  }
}

late _SetsApi _sets;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
  await tester.pump();
}

/// Opens the set, from the list of sets, as its owner changes it, and asks to
/// delete it.
Future<void> _askToDelete(
  WidgetTester tester,
  Map<String, Object?> user, {
  ScoreSet? gig,
}) async {
  tester.view
    ..physicalSize = const Size(800, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final set = gig ?? _gig();
  _sets = _SetsApi(set);
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(user: user);
    await GetIt.I<SetsDatabase>().put(set);
    for (final MapEntry(key: id, value: title) in _titles.entries) {
      await GetIt.I<ScoresDatabase>().put(
        Score(
          id: id,
          lastChangedAt: DateTime.utc(2026),
          fileLastChangedAt: DateTime.utc(2026),
          work: Work(title: title),
        ),
      );
    }
  });
  GetIt.I
    ..unregister<ScoresApi>()
    ..registerSingleton<ScoresApi>(TestScoresApi())
    ..unregister<SetsApi>()
    ..registerSingleton<SetsApi>(_sets);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: AppRouter().config(
        deepLinkBuilder: (_) => DeepLink([
          const SetsRoute(),
          SetDetailRoute(setId: set.id),
        ]),
      ),
    ),
  );
  await _settle(tester);
  await tester.tap(find.byTooltip('Change the set'));
  await _settle(tester);
  await tester.dragUntilVisible(
    find.text('Delete this set'),
    find.byType(ListView),
    const Offset(0, -300),
  );
  await tester.tap(find.text('Delete this set'));
  await tester.pumpAndSettle();
  expect(find.text('Delete this set?'), findsOneWidget);
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.text('Delete'));
  await _settle(tester);
}

Finder get _withItsScores => find.text('Delete the scores in it as well');

Future<Set<String>> _scoresOnThisDevice(WidgetTester tester) async {
  final scores = await tester.runAsync(
    () => GetIt.I<ScoresDatabase>().getAll(),
  );
  return {for (final score in scores!) score.id};
}

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets(
    'does not offer the scores to somebody who may not delete them',
    (tester) async {
      await _askToDelete(tester, _viewer);

      expect(_withItsScores, findsNothing);
      expect(
        find.text('The scores in it stay where they are.'),
        findsOneWidget,
      );

      await _confirm(tester);

      expect(_sets.deleted, isTrue);
      expect(_sets.withScores, isFalse);
    },
  );

  testWidgets('does not offer scores when every song is on paper', (
    tester,
  ) async {
    await _askToDelete(tester, _editor, gig: _gig(onlyOnPaper: true));

    expect(_withItsScores, findsNothing);
  });

  testWidgets('keeps everything when it is kept', (tester) async {
    await _askToDelete(tester, _editor);

    await tester.tap(_withItsScores);
    await tester.pump();
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();

    expect(find.text('Delete this set?'), findsNothing);
    expect(_sets.deleted, isFalse);
  });

  testWidgets('leaves the scores where they are unless asked to', (
    tester,
  ) async {
    await _askToDelete(tester, _editor);

    expect(_withItsScores, findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );

    await _confirm(tester);

    expect(_sets.deleted, isTrue);
    expect(_sets.withScores, isFalse);
    expect(await _scoresOnThisDevice(tester), _titles.keys.toSet());
  });

  testWidgets('deletes the scores in it, in the same request, when asked to', (
    tester,
  ) async {
    await _askToDelete(tester, _editor);

    await tester.tap(_withItsScores);
    await tester.pump();
    expect(find.textContaining('cannot be brought back'), findsOneWidget);
    await _confirm(tester);

    expect(_sets.deleted, isTrue);
    expect(_sets.withScores, isTrue);
    expect(await _scoresOnThisDevice(tester), isEmpty);
    expect(find.text('The set and its 3 scores are deleted.'), findsOneWidget);
  });

  testWidgets('keeps a score that is also in a collection, and says which', (
    tester,
  ) async {
    await _askToDelete(tester, _editor);
    _sets.inACollection.add('blue-bossa');

    await tester.tap(_withItsScores);
    await tester.pump();
    await _confirm(tester);

    expect(_sets.deleted, isTrue);
    expect(await _scoresOnThisDevice(tester), {'blue-bossa'});
    expect(
      find.textContaining(
        'The set is deleted, and 2 of the 3 scores in it. One is kept, '
        'because it is also in another set or in a collection: "Blue Bossa".',
      ),
      findsOneWidget,
    );
  });

  testWidgets('deletes nothing when the server does not', (tester) async {
    await _askToDelete(tester, _editor);
    _sets.refusesToDelete = true;

    await tester.tap(_withItsScores);
    await tester.pump();
    await _confirm(tester);

    expect(_sets.deleted, isFalse);
    expect(await _scoresOnThisDevice(tester), _titles.keys.toSet());
    expect(find.textContaining('The set could not be deleted'), findsOneWidget);
    expect(find.text('The Wedding'), findsWidgets);
  });
}
