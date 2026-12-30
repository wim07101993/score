import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sets/widgets/entry_description_field.dart';
import 'package:score/features/sets/widgets/remove_entry_button.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/router.dart';
import 'package:score/widgets/semitone_up_button.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';
import '../../../test_uploads.dart';

const _owner = {
  'sub': 'librarian',
  'roles': {'score_viewer': <String, dynamic>{}},
};

final _gig = ScoreSet(
  id: 'wedding',
  title: 'The Wedding',
  description: '',
  entries: [
    SetEntry(
      id: 'opener',
      scoreId: 'misty',
      description: '',
      transposition: 2,
      view: ScoreViewSettings(transposition: 3, hiddenParts: [], zoom: 1),
    ),
  ],
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: DateTime.utc(2026),
);

class _Api() extends SetsApi {
  this : super(clientFactory: testClientFactory());

  final List<String> requests = [];
  final List<Map<String, Object?>> written = [];

  /// Entries are only written once it is done.
  final answer = Completer<void>();
  bool isRefusing = false;

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<SyncChanges<ScoreSet>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (changed: [_gig], deleted: const <DeletedEntity>[]);

  @override
  Future<ScoreSet?> getSet(String setId) async => _gig;

  @override
  Future<FetchedPoster?> getPoster(String setId, {String? ifNoneMatch}) async =>
      null;

  @override
  Future<({SetEntry entry, int? position})> putEntry(
    String setId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    requests.add('put $entryId');
    written.add(writeEntry);
    await answer.future;
    if (isRefusing) {
      throw Exception('refused');
    }
    return (
      entry: SetEntry(
        id: entryId,
        scoreId: writeEntry['score_id'] as String?,
        description: writeEntry['description']! as String,
        transposition: writeEntry['transposition']! as int,
      ),
      position: null,
    );
  }

  @override
  Future<void> deleteEntry(String setId, String entryId) async {
    requests.add('delete $entryId');
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
  await tester.pump();
}

Future<_Api> _open(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(800, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(user: _owner);
    await GetIt.I<SetsDatabase>().put(_gig);
  });
  final api = _Api();
  GetIt.I
    ..unregister<ScoresApi>()
    ..registerSingleton<ScoresApi>(TestScoresApi())
    ..unregister<SetsApi>()
    ..registerSingleton<SetsApi>(api);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: AppRouter().config(
        deepLinkBuilder: (_) => DeepLink([SetDetailRoute(setId: _gig.id)]),
      ),
    ),
  );
  await _settle(tester);
  return api;
}

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets('another key keeps the note that was just typed', (tester) async {
    final api = await _open(tester);
    await tester.tap(find.byTooltip('Change the set'));
    await _settle(tester);

    await tester.enterText(find.byType(EntryDescriptionField), 'slow');
    FocusManager.instance.primaryFocus?.unfocus();
    await _settle(tester);
    await tester.tap(find.byType(SemitoneUpButton).first);
    await _settle(tester);
    api.answer.complete();
    await _settle(tester);

    expect(api.written.last['description'], 'slow');
    expect(api.written.last['transposition'], 3);
  });

  testWidgets('a note typed before a song is taken out does not put it back', (
    tester,
  ) async {
    final api = await _open(tester);
    await tester.tap(find.byTooltip('Change the set'));
    await _settle(tester);

    await tester.enterText(find.byType(EntryDescriptionField), 'slow');
    FocusManager.instance.primaryFocus?.unfocus();
    await _settle(tester);
    await tester.tap(find.byType(RemoveEntryButton));
    await _settle(tester);
    expect(api.requests, ['put opener']);

    api.answer.complete();
    await _settle(tester);
    expect(api.requests, ['put opener', 'delete opener']);
    expect(find.byType(EntryDescriptionField), findsNothing);
  });

  testWidgets('a note that was not written as the page closed is told', (
    tester,
  ) async {
    final api = await _open(tester);
    await tester.tap(find.byTooltip('Change the set'));
    await _settle(tester);
    api.isRefusing = true;
    await tester.enterText(find.byType(EntryDescriptionField), 'slow');

    unawaited(
      tester.element(find.byType(EntryDescriptionField)).router.replaceAll([
        const SetsRoute(),
      ]),
    );
    await _settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(find.byType(EntryDescriptionField), findsNothing);

    api.answer.complete();
    await _settle(tester);
    expect(find.textContaining('could not be written'), findsWidgets);
  });
}
