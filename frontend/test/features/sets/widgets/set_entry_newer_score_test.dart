import 'dart:io';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/scores/widgets/score_detail/score_about.dart';
import 'package:score/features/scores/widgets/score_detail/update_score_button.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/score_snapshots.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/router.dart';
import 'package:score/storage/api_exception.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';

const _viewer = {
  'sub': 'player',
  'roles': {'score_viewer': <String, dynamic>{}},
};

final _rehearsed = File(
  '../test/example_data/BeetAnGeSample.musicxml',
).readAsStringSync();
final _corrected = '$_rehearsed<!-- corrected -->';

SetEntry _entryPlaying(String music, {required bool hasNewerScore}) => SetEntry(
  id: 'opener',
  scoreId: 'beethoven',
  scoreDigest: ScoreSnapshots.digestOf(music),
  hasNewerScore: hasNewerScore,
  description: '',
  transposition: 0,
);

class _Api() extends SetsApi {
  this : super(clientFactory: testClientFactory());

  String music = _rehearsed;
  bool isOffline = false;

  @override
  Future<bool> canBeReached() async => false;

  void _failWhenOffline() {
    if (isOffline) {
      throw ApiException(message: 'no', statusCode: null, problem: null);
    }
  }

  @override
  Future<String?> getEntryScore(String setId, String entryId) async {
    _failWhenOffline();
    return music;
  }

  @override
  Future<SetEntry> updateEntryScore(String setId, String entryId) async {
    _failWhenOffline();
    music = _corrected;
    return _entryPlaying(music, hasNewerScore: false);
  }
}

void main() {
  late _Api api;

  tearDown(() => GetIt.I.popScope());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pumpAndSettle();
  }

  /// Opens the song while the library has the corrected version.
  Future<void> open(
    WidgetTester tester, {
    bool isOwner = true,
    bool hasNewerScore = true,
    bool isOffline = false,
  }) async {
    tester.view
      ..physicalSize = const Size(1400, 1200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _Api()..isOffline = isOffline;
    await tester.runAsync(() async {
      await GetIt.I.registerForTesting(user: _viewer);
      GetIt.I.unregister<SetsApi>();
      GetIt.I.registerSingleton<SetsApi>(api);
      await GetIt.I<ScoreDocuments>().write('beethoven', _corrected);
      await GetIt.I<ScoresDatabase>().put(
        Score(id: 'beethoven', lastChangedAt: DateTime.utc(2026)),
      );
      await GetIt.I<SetsDatabase>().put(
        ScoreSet(
          id: 'friday',
          title: 'Friday',
          description: '',
          entries: [_entryPlaying(_rehearsed, hasNewerScore: hasNewerScore)],
          sharedWith: const [],
          isOwner: isOwner,
          lastChangedAt: DateTime.utc(2026),
        ),
      );
    });
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: AppRouter().config(
          deepLinkBuilder: (_) => DeepLink([
            SetEntryRoute(setId: 'friday', entryId: 'opener'),
          ]),
        ),
      ),
    );
    await settle(tester);
  }

  String playedOn(WidgetTester tester) =>
      tester.widget<ScoreAbout>(find.byType(ScoreAbout)).score.musicxml;

  testWidgets('the music stays as it was until the owner updates it', (
    tester,
  ) async {
    await open(tester);
    expect(playedOn(tester), _rehearsed);

    await tester.tap(find.byType(UpdateScoreButton));
    await settle(tester);

    expect(playedOn(tester), _corrected);
    expect(find.byType(UpdateScoreButton), findsNothing);
  });

  testWidgets('an update that fails leaves the music and says so', (
    tester,
  ) async {
    await open(tester);
    api.isOffline = true;

    await tester.tap(find.byType(UpdateScoreButton));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(SnackBar), findsOneWidget);
    expect(playedOn(tester), _rehearsed);
    expect(find.byType(UpdateScoreButton), findsOneWidget);
  });

  testWidgets('there is no button when there is nothing newer', (tester) async {
    await open(tester, hasNewerScore: false);
    expect(playedOn(tester), _rehearsed);
    expect(find.byType(UpdateScoreButton), findsNothing);
  });

  testWidgets('nor on the set of somebody else', (tester) async {
    await open(tester, isOwner: false);
    expect(playedOn(tester), _rehearsed);
    expect(find.byType(UpdateScoreButton), findsNothing);
  });

  testWidgets('music that cannot be fetched is read as the device has it', (
    tester,
  ) async {
    await open(tester, isOffline: true);
    expect(playedOn(tester), _corrected);
  });
}
