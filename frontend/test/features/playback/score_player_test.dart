import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/score_player.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

import 'test_sound_output.dart';
import 'test_sounds.dart';

class _BrokenSoundOutput() extends TestSoundOutput {
  @override
  Future<void> bringIn(InstrumentSound sound, Uint8List file) async =>
      throw StateError('no speakers');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ScoreController controller;
  late InMemoryKeptSounds kept;
  late TestSoundOutput output;
  late ScorePlayer player;
  late bool isDisposed;

  Future<void> keep(String name) async {
    final file = soundFile();
    await kept.write(soundOf(name, file), file);
  }

  setUp(() async {
    // A voice and a piano.
    controller = ScoreController(
      score: parseMusicXml(
        File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
      ),
    );
    kept = InMemoryKeptSounds();
    await keep('voice');
    await keep('piano');
    output = TestSoundOutput();
    player = ScorePlayer(
      controller: controller,
      kept: kept,
      logger: Logger.detached('test'),
      openOutput: () => output,
    );
    isDisposed = false;
    addTearDown(() {
      if (!isDisposed) player.dispose();
      controller.dispose();
    });
  });

  void hide(int part) =>
      controller.setPartVisible(controller.score.parts[part], false);

  void show(int part) =>
      controller.setPartVisible(controller.score.parts[part], true);

  test('plays, pauses, goes on and stops', () async {
    await player.play();
    expect(player.value, PlaybackActivity.playing);
    expect(output.lines.map((line) => line.sound), [
      InstrumentSound.voice,
      InstrumentSound.piano,
    ]);
    player.pause();
    expect(player.value, PlaybackActivity.paused);
    await player.play();
    expect(player.value, PlaybackActivity.playing);
    await player.stop();
    expect(player.value, PlaybackActivity.stopped);

    expect(output.asked, [
      'bring in voice',
      'bring in piano',
      'start without {}',
      'pause',
      'resume',
      'stop',
    ]);
  });

  test('is stopped at the end, and plays again with what is ready', () async {
    await player.play();
    output.end!();
    expect(player.value, PlaybackActivity.stopped);

    output.asked.clear();
    await player.play();
    expect(output.asked, ['start without {}']);
  });

  test('a hidden part is silent, and its instrument is not needed', () async {
    await kept.remove((await kept.list()).firstWhere((s) => s.name == 'voice'));
    hide(0);

    await player.play();

    expect(output.asked, ['bring in piano', 'start without {0}']);
  });

  test('a part joins in when it is shown, and leaves when hidden', () async {
    hide(0);
    await player.play();
    output.asked.clear();

    show(0);
    await pumpEventQueue();
    hide(1);
    await pumpEventQueue();

    expect(output.asked, ['silence {}', 'bring in voice', 'silence {1}']);
  });

  test('sounds in the key on the screen', () async {
    controller.transposeBySemitones(2);
    await player.play();
    final written = parseMusicXml(
      File('../test/example_data/BeetAnGeSample.musicxml').readAsStringSync(),
    );
    final asWritten = TestSoundOutput();
    final other = ScorePlayer(
      controller: ScoreController(score: written),
      kept: kept,
      logger: Logger.detached('test'),
      openOutput: () => asWritten,
    );
    addTearDown(other.dispose);
    await other.play();
    expect(
      output.lines.first.notes.first.key,
      asWritten.lines.first.notes.first.key + 2,
    );

    output.asked.clear();
    controller.transposeBySemitones(-3);
    await pumpEventQueue();
    expect(output.asked, ['transpose -3']);

    // The next time the notes themselves are in that key.
    await player.stop();
    await player.play();
    expect(output.asked, ['transpose -3', 'stop', 'start without {}']);
    expect(
      output.lines.first.notes.first.key,
      asWritten.lines.first.notes.first.key - 1,
    );
  });

  test('says which instruments are not here, and plays nothing', () async {
    await kept.remove((await kept.list()).firstWhere((s) => s.name == 'voice'));

    await expectLater(
      player.play(),
      throwsA(
        isA<InstrumentsMissingException>().having(
          (error) => error.sounds,
          'sounds',
          {InstrumentSound.voice},
        ),
      ),
    );
    expect(player.value, PlaybackActivity.stopped);
    expect(output.asked, isEmpty);
  });

  test('stopping while it gets ready keeps it from starting', () async {
    final hold = Completer<void>();
    output.hold = hold.future;
    final playing = player.play();
    await pumpEventQueue();
    expect(player.value, PlaybackActivity.preparing);

    await player.stop();
    hold.complete();
    await playing;

    expect(player.value, PlaybackActivity.stopped);
    expect(output.asked, isNot(contains('start without {}')));
  });

  test('pauses when the app is left, and does not go on by itself', () async {
    await player.play();
    final binding = TestWidgetsFlutterBinding.instance;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }

    expect(player.value, PlaybackActivity.paused);
  });

  test('is silent once the page is gone', () async {
    await player.play();
    player.dispose();
    isDisposed = true;

    expect(output.asked.last, 'close');
  });

  test('leaving the app while it gets ready keeps it from starting', () async {
    final hold = Completer<void>();
    output.hold = hold.future;
    final playing = player.play();
    await pumpEventQueue();
    player.pause();
    hold.complete();
    await playing;

    expect(player.value, PlaybackActivity.stopped);
    expect(output.asked, isNot(contains(startsWith('start'))));
  });

  test('speakers that did not open are replaced the next time', () async {
    final broken = _BrokenSoundOutput();
    final outputs = [broken, output];
    final player = ScorePlayer(
      controller: controller,
      kept: kept,
      logger: Logger.detached('test'),
      openOutput: () => outputs.removeAt(0),
    );
    addTearDown(player.dispose);

    await expectLater(player.play(), throwsStateError);
    expect(player.value, PlaybackActivity.stopped);
    expect(broken.asked, ['close']);

    await player.play();
    expect(player.value, PlaybackActivity.playing);
  });
}
