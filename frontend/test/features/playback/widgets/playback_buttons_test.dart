import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/playback/score_player.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

import '../../../test_get_it.dart';
import '../test_sound_output.dart';
import '../test_sounds.dart';

const _musicxml = '''
<score-partwise version="4.0">
  <part-list>
    <score-part id="P1"><part-name>Violin</part-name></score-part>
  </part-list>
  <part id="P1"><measure number="1">
    <attributes><divisions>1</divisions></attributes>
    <note><pitch><step>A</step><octave>4</octave></pitch>
      <duration>4</duration><type>whole</type></note>
  </measure></part>
</score-partwise>
''';

void main() {
  late TestSoundOutput output;

  tearDown(() => GetIt.I.popScope());

  Future<void> show(
    WidgetTester tester, {
    bool isOn = true,
    bool hasViolin = true,
    Size size = const Size(1200, 800),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    output = TestSoundOutput();
    await tester.runAsync(() async {
      await GetIt.I.registerForTesting();
      GetIt.I.unregister<ScorePlayer>();
      GetIt.I.registerFactoryParam<ScorePlayer, ScoreController, void>(
        (controller, _) => ScorePlayer(
          controller: controller,
          kept: GetIt.I(),
          logger: Logger.detached('test'),
          openOutput: () => output,
        ),
      );
      if (isOn) await GetIt.I<SettingsStore>().write('playback', 'true');
      if (hasViolin) {
        final file = soundFile();
        await GetIt.I<KeptSounds>().write(soundOf('violin', file), file);
      }
      await pumpEventQueue();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ScoreDetailsScaffold(
          isLoading: false,
          score: ScoreWithMusicxml(
            metadata: Score(id: 'a', lastChangedAt: DateTime.utc(2026)),
            musicxml: _musicxml,
            score: parseMusicXml(_musicxml),
          ),
          isPerforming: true,
          onPerformingChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a score has no play button while playback is off', (
    tester,
  ) async {
    await show(tester, isOn: false);
    expect(find.byTooltip('Play'), findsNothing);

    await tester.runAsync(() async {
      await GetIt.I<SettingsStore>().write('playback', 'true');
      await pumpEventQueue();
    });
    await tester.pump();
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('plays, pauses and stops', (tester) async {
    await show(tester);
    expect(find.byTooltip('Stop'), findsNothing);

    await tap(tester, 'Play');
    await tap(tester, 'Pause');
    await tap(tester, 'Play');
    await tap(tester, 'Stop');

    expect(output.asked.skip(1), [
      'start without {}',
      'pause',
      'resume',
      'stop',
    ]);
    expect(find.byTooltip('Stop'), findsNothing);
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('says that an instrument is not here yet', (tester) async {
    await show(tester, hasViolin: false);
    await tap(tester, 'Play');

    expect(find.textContaining('not on this device yet'), findsNothing);
    expect(
      find.textContaining('Not every instrument of this score'),
      findsOneWidget,
    );
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('leaving the page ends the music', (tester) async {
    await show(tester);
    await tap(tester, 'Play');
    await tester.pumpWidget(const SizedBox());

    expect(output.asked.last, 'close');
  });

  testWidgets('turning playback off ends the music', (tester) async {
    await show(tester);
    await tap(tester, 'Play');
    await tester.runAsync(() async {
      await GetIt.I<SettingsStore>().write('playback', 'false');
      await pumpEventQueue();
    });
    await tester.pump();

    expect(output.asked.last, 'close');
    expect(find.byTooltip('Pause'), findsNothing);
  });

  testWidgets('takes the place of the zoom buttons on a phone', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await show(tester, size: const Size(360, 700));

    expect(find.byTooltip('Bigger'), findsNothing);
    expect(find.byTooltip('Play'), findsOneWidget);
    await tap(tester, 'Play');
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });
}
