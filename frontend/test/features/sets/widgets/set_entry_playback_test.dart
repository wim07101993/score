import 'dart:io';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/playback/score_player.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:score/router.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

import '../../../test_get_it.dart';
import '../../../widgets/test_screen.dart';
import '../../playback/test_sound_output.dart';
import '../../playback/test_sounds.dart';

final _gig = ScoreSet(
  id: 'friday',
  title: 'Friday',
  description: '',
  entries: [
    SetEntry(
      id: 'opener',
      scoreId: 'beethoven',
      description: '',
      transposition: 2,
      view: ScoreViewSettings(
        transposition: 0,
        hiddenParts: const ['P1'],
        zoom: 1,
      ),
    ),
  ],
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: DateTime.utc(2026),
);

void main() {
  late TestScreen screen;

  setUp(() => screen = TestScreen()..install());

  tearDown(() => GetIt.I.popScope());

  Future<TestSoundOutput> playOnPhone(
    WidgetTester tester, {
    bool isPerforming = true,
  }) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    tester.view
      ..physicalSize = const Size(360, 700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final output = TestSoundOutput();
    await tester.runAsync(() async {
      await GetIt.I.registerForTesting(
        user: {
          'sub': 'player',
          'roles': {'score_viewer': <String, dynamic>{}},
        },
      );
      GetIt.I.unregister<ScorePlayer>();
      GetIt.I.registerFactoryParam<ScorePlayer, ScoreController, void>(
        (controller, _) => ScorePlayer(
          controller: controller,
          kept: GetIt.I(),
          logger: Logger.detached('test'),
          openOutput: () => output,
        ),
      );
      await GetIt.I<SettingsStore>().write('playback', 'true');
      final file = soundFile();
      await GetIt.I<KeptSounds>().write(soundOf('piano', file), file);
      await GetIt.I<ScoreDocuments>().write(
        'beethoven',
        File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
      );
      await GetIt.I<ScoresDatabase>().put(
        Score(id: 'beethoven', lastChangedAt: DateTime.utc(2026)),
      );
      await GetIt.I<SetsDatabase>().put(_gig);
    });
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: AppRouter().config(
          deepLinkBuilder: (_) => DeepLink([
            SetEntryRoute(
              setId: 'friday',
              entryId: 'opener',
              isPerforming: isPerforming,
            ),
          ]),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pumpAndSettle();
    if (isPerforming) {
      expect(find.byTooltip('Draw on the score'), findsOneWidget);
    }

    await tester.tap(find.byTooltip('Play'));
    await tester.pumpAndSettle();
    return output;
  }

  testWidgets('a song in a set is played on a phone as it is shown there', (
    tester,
  ) async {
    final output = await playOnPhone(tester);

    // The voice is hidden, so that only the piano has to be here.
    expect(output.asked, ['bring in piano', 'start without {0}']);
    expect(find.byTooltip('Draw on the score'), findsNothing);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Stop'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Draw on the score'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the music pauses when another page covers it', (tester) async {
    final output = await playOnPhone(tester);

    await tester.tap(find.byTooltip('Open the set'));
    await tester.pumpAndSettle();

    expect(output.asked.last, 'pause');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the screen stays on while the music plays', (tester) async {
    await playOnPhone(tester, isPerforming: false);
    expect(screen.isKeptOn, isTrue);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(screen.isKeptOn, isFalse);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the screen stays on while performing, music or not', (
    tester,
  ) async {
    await playOnPhone(tester);

    await tester.tap(find.byTooltip('Stop'));
    await tester.pumpAndSettle();
    expect(screen.isKeptOn, isTrue);
    debugDefaultTargetPlatformOverride = null;
  });
}
