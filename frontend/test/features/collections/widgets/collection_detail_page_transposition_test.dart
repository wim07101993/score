import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/router.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/widgets/semitone_down_button.dart';
import 'package:score/widgets/semitone_up_button.dart';
import 'package:score/widgets/semitones.dart';

import '../../../test_api.dart';
import '../../../test_get_it.dart';
import '../../../test_uploads.dart';

const _owner = {
  'sub': 'librarian',
  'roles': {'score_viewer': <String, dynamic>{}},
};

/// How long a counter waits after the last press before it is written, and a
/// little more.
const _writeDelay = Duration(milliseconds: 600);

Collection _book({int all = 0, int mine = 0}) => Collection(
  id: 'book',
  title: 'The Real Book',
  description: '',
  entries: [
    CollectionEntry(
      id: 'autumn',
      scoreId: 'autumn-leaves',
      transposition: all,
      view: ScoreViewSettings(
        transposition: mine,
        hiddenParts: const [],
        zoom: 1,
      ),
    ),
  ],
  sharedWith: const [],
  isOwner: true,
  canEdit: true,
  lastChangedAt: DateTime.utc(2026),
);

/// A server that keeps one collection and every write it was sent, and that
/// can be as slow as the real one is.
class _Api(var Collection collection) extends CollectionsApi {
  this : super(clientFactory: testClientFactory());

  /// While set, every write is only answered once it is done.
  Completer<void>? answer;

  bool refuses = false;

  final List<int> entryWrites = [];
  final List<int> viewWrites = [];
  final List<String> removed = [];

  Future<void> _answer() async {
    await answer?.future;
    if (refuses) {
      throw ApiException(
        message: 'nothing answered',
        statusCode: null,
        problem: null,
      );
    }
  }

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<SyncChanges<Collection>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (changed: [collection], deleted: const <DeletedEntity>[]);

  @override
  Future<Collection?> getCollection(String collectionId) async => collection;

  @override
  Future<CollectionCover?> getCover(
    Collection collection, {
    CollectionCover? kept,
  }) async => null;

  @override
  Future<CollectionEntry> putEntry(
    String collectionId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    entryWrites.add(writeEntry['transposition']! as int);
    await _answer();
    final saved = collection.entries.single.copyWith(
      transposition: writeEntry['transposition']! as int,
    );
    collection = collection.copyWith(entries: [saved]);
    return saved;
  }

  @override
  Future<ScoreViewSettings> putEntryView(
    String collectionId,
    String entryId,
    Map<String, Object?> writeView,
  ) async {
    viewWrites.add(writeView['transposition']! as int);
    await _answer();
    final saved = ScoreViewSettings.fromJson(writeView);
    collection = collection.copyWith(
      entries: [collection.entries.single.copyWith(view: saved)],
    );
    return saved;
  }

  @override
  Future<void> deleteEntry(String collectionId, String entryId) async {
    removed.add(entryId);
    await _answer();
    collection = collection.copyWith(entries: const []);
  }
}

/// Lets what was started — a write, the store telling the page about it — run
/// to the end, in less time than a counter waits before it is written.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
  await tester.pump();
}

/// Opens the collection as its owner changes it.
Future<_Api> _change(WidgetTester tester, Collection collection) async {
  tester.view
    ..physicalSize = const Size(800, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = _Api(collection);
  await tester.runAsync(() async {
    await GetIt.I.registerForTesting(user: _owner);
    await GetIt.I<CollectionsDatabase>().put(collection);
  });
  GetIt.I
    ..unregister<ScoresApi>()
    ..registerSingleton<ScoresApi>(TestScoresApi())
    ..unregister<CollectionsApi>()
    ..registerSingleton<CollectionsApi>(api);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: AppRouter().config(
        deepLinkBuilder: (_) =>
            DeepLink([CollectionDetailRoute(collectionId: collection.id)]),
      ),
    ),
  );
  await _settle(tester);
  await tester.tap(find.byTooltip('Change the collection'));
  await _settle(tester);
  return api;
}

Finder _counter(String label) => find.widgetWithText(Semitones, label);

Future<void> _press(
  WidgetTester tester,
  String label,
  Type button, {
  int times = 1,
}) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(
      find.descendant(of: _counter(label), matching: find.byType(button)),
    );
    await tester.pump();
  }
}

/// What the counter called [label] shows.
String _shown(WidgetTester tester, String label) {
  final texts = tester
      .widgetList<Text>(
        find.descendant(of: _counter(label), matching: find.byType(Text)),
      )
      .map((text) => text.data)
      .toList();
  expect(texts.first, label);
  return texts.last!;
}

Future<CollectionEntry> _stored(WidgetTester tester) async {
  final collection = await tester.runAsync(
    () => GetIt.I<CollectionsDatabase>().get('book'),
  );
  return collection!.entries.single;
}

void main() {
  tearDown(() => GetIt.I.popScope());

  testWidgets(
    'a counter follows its buttons at once, and is written once they are '
    'let go',
    (tester) async {
      final api = await _change(tester, _book());

      await _press(tester, 'all', SemitoneUpButton, times: 3);

      expect(_shown(tester, 'all'), '+3');
      expect(find.text('= +3 semitones · capo 3'), findsOneWidget);
      expect(api.entryWrites, isEmpty);

      await tester.pump(_writeDelay);
      await _settle(tester);

      expect(api.entryWrites, [3]);
      expect(_shown(tester, 'all'), '+3');
      expect((await _stored(tester)).transposition, 3);
    },
  );

  testWidgets(
    'a counter is pressed on while the server is still answering, and what '
    'was pressed is written after it',
    (tester) async {
      final api = await _change(tester, _book());
      api.answer = Completer<void>();

      await _press(tester, 'all', SemitoneUpButton);
      await tester.pump(_writeDelay);
      await _settle(tester);
      expect(api.entryWrites, [1]);

      await _press(tester, 'all', SemitoneUpButton, times: 4);
      expect(_shown(tester, 'all'), '+5');
      expect(find.text('= +5 semitones · capo 5'), findsOneWidget);

      await tester.pump(_writeDelay);
      await _settle(tester);
      expect(api.entryWrites, [1], reason: 'one write at a time');
      expect(_shown(tester, 'all'), '+5');

      api.answer!.complete();
      api.answer = null;
      await _settle(tester);

      expect(api.entryWrites, [1, 5]);
      expect(_shown(tester, 'all'), '+5');
      expect((await _stored(tester)).transposition, 5);
    },
  );

  testWidgets('how you read it is counted the same way', (tester) async {
    final api = await _change(tester, _book(all: 2));

    await _press(tester, 'me', SemitoneDownButton, times: 3);

    expect(_shown(tester, 'me'), '-3');
    expect(find.text('= -1 semitones · capo 11'), findsOneWidget);
    expect(api.viewWrites, isEmpty);

    await tester.pump(_writeDelay);
    await _settle(tester);

    expect(api.viewWrites, [-3]);
    expect(api.entryWrites, isEmpty);
    expect(_shown(tester, 'me'), '-3');
    expect((await _stored(tester)).view.transposition, -3);
  });

  testWidgets('a counter that could not be written says what is stored', (
    tester,
  ) async {
    final api = await _change(tester, _book(all: 2));
    api.refuses = true;

    await _press(tester, 'all', SemitoneUpButton, times: 2);
    expect(_shown(tester, 'all'), '+4');

    await tester.pump(_writeDelay);
    await _settle(tester);

    expect(api.entryWrites, [4]);
    expect(_shown(tester, 'all'), '+2');
    expect(find.text('= +2 semitones · capo 2'), findsOneWidget);
    expect(
      find.textContaining('could not be put into the collection'),
      findsOneWidget,
    );
  });

  testWidgets('what is waiting is written when the collection is done', (
    tester,
  ) async {
    final api = await _change(tester, _book());

    await _press(tester, 'all', SemitoneDownButton, times: 2);
    await _press(tester, 'me', SemitoneUpButton);
    await tester.tap(find.byTooltip('Done changing it'));
    await _settle(tester);

    expect(api.entryWrites, [-2]);
    expect(api.viewWrites, [1]);
    final stored = await _stored(tester);
    expect(stored.transposition, -2);
    expect(stored.view.transposition, 1);
  });

  testWidgets(
    'a press that is still waiting is not written after the piece is taken '
    'out',
    (tester) async {
      final api = await _change(tester, _book());

      await _press(tester, 'all', SemitoneUpButton);
      await _press(tester, 'me', SemitoneUpButton);
      await tester.tap(find.byTooltip('Take out of the collection'));
      await tester.pump(_writeDelay);
      await _settle(tester);

      expect(api.removed, ['autumn']);
      expect(api.entryWrites, isEmpty);
      expect(api.viewWrites, isEmpty);
      expect(find.byType(Semitones), findsNothing);
    },
  );

  testWidgets(
    'what a sync changed is shown, but not over presses that are waiting',
    (tester) async {
      final api = await _change(tester, _book());

      await tester.runAsync(
        () => GetIt.I<CollectionsDatabase>().put(_book(all: 4, mine: 1)),
      );
      await _settle(tester);
      expect(_shown(tester, 'all'), '+4');
      expect(_shown(tester, 'me'), '+1');

      await _press(tester, 'all', SemitoneUpButton);
      await tester.runAsync(
        () => GetIt.I<CollectionsDatabase>().put(_book(all: -6, mine: 3)),
      );
      await _settle(tester);
      expect(_shown(tester, 'all'), '+5');
      expect(_shown(tester, 'me'), '+3');

      await tester.pump(_writeDelay);
      await _settle(tester);
      expect(api.entryWrites, [5]);
      expect(_shown(tester, 'all'), '+5');
    },
  );
}
