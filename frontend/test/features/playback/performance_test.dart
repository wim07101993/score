import 'dart:math';
import 'dart:typed_data';

import 'package:dart_melty_soundfont/soundfont.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/performance.dart';
import 'package:score/features/playback/performed_line.dart';
import 'package:score/features/playback/timed_score.dart';

import 'test_sound_font.dart';

void main() {
  final hum = SoundFont.fromByteData(testSoundFont());

  TimedNote note(
    double start,
    double end, {
    int key = 69,
    Touch touch = Touch.sustained,
    int velocity = 80,
  }) => TimedNote(
    key: key,
    start: start,
    end: end,
    velocity: velocity,
    touch: touch,
  );

  PerformedLine line(
    List<TimedNote> notes, {
    int part = 0,
    InstrumentSound sound = InstrumentSound.violin,
    List<LoudnessPoint> loudness = const [LoudnessPoint(0, 80)],
  }) => PerformedLine(
    part: part,
    sound: sound,
    notes: notes,
    loudness: loudness,
  );

  Performance performance(
    List<PerformedLine> lines, {
    double seconds = 4,
    bool isComplete = true,
  }) {
    final performance = Performance(lines: lines, musicSeconds: seconds);
    if (isComplete) {
      for (final sound in {for (final line in lines) line.sound}) {
        performance.bringIn(sound, hum);
      }
    }
    return performance;
  }

  Int16List renderSeconds(Performance performance, double seconds) =>
      performance.render((seconds * Performance.sampleRate).round());

  double levelOf(Int16List sound) => sqrt(
    sound.fold(0.0, (sum, value) => sum + value * value) / sound.length,
  );

  double hertzOf(Int16List sound) {
    var crossings = 0;
    for (var i = 2; i < sound.length; i += 2) {
      if (sound[i - 2] < 0 && sound[i] >= 0) crossings++;
    }
    return crossings / (sound.length / 2 / Performance.sampleRate);
  }

  test('a note is heard when it is played, at its own pitch', () {
    final playing = performance([
      line([note(1, 2, key: 81)]),
    ]);

    expect(levelOf(renderSeconds(playing, .9)), 0);
    renderSeconds(playing, .3);
    final sound = renderSeconds(playing, .5);
    expect(levelOf(sound), greaterThan(300));
    expect(hertzOf(sound), closeTo(testToneHertz * 2, 6));
    renderSeconds(playing, 2);
    expect(levelOf(renderSeconds(playing, .2)), lessThan(5));
  });

  test('a soft note echoes as long as a loud one', () {
    final church = SoundFont.fromByteData(testSoundFont(reverb: 280));
    (double, double) noteAndEchoOf(int velocity) {
      final playing = performance([
        line([note(0, 1, velocity: velocity)]),
      ], isComplete: false)..bringIn(InstrumentSound.violin, church);
      final during = levelOf(renderSeconds(playing, 1));
      renderSeconds(playing, .2);
      return (during, levelOf(renderSeconds(playing, .3)));
    }

    final (loud, loudEcho) = noteAndEchoOf(110);
    final (soft, softEcho) = noteAndEchoOf(35);

    expect(softEcho / soft, closeTo(loudEcho / loud, loudEcho / loud * .1));
  });

  test('it ends a while after the last note', () {
    final playing = performance([
      line([note(0, 1)]),
    ], seconds: 1);

    renderSeconds(playing, 3.4);
    expect(playing.isFinished, isFalse);
    renderSeconds(playing, .2);
    expect(playing.isFinished, isTrue);
  });

  test('a silent part is not heard, and the others are', () {
    final playing = performance([
      line([note(0, 4)]),
      line([note(0, 4, key: 81)], part: 1),
    ]);
    renderSeconds(playing, .5);

    playing.silence({0});
    renderSeconds(playing, 1);
    expect(hertzOf(renderSeconds(playing, .5)), closeTo(882, 6));

    playing.silence({0, 1});
    renderSeconds(playing, 1);
    expect(levelOf(renderSeconds(playing, .2)), lessThan(5));
  });

  test('a part that is no longer silent is heard halfway its note', () {
    final playing = performance([
      line([note(0, 4)]),
    ])..silence({0});
    expect(levelOf(renderSeconds(playing, 1)), 0);

    playing.silence({});
    renderSeconds(playing, .2);
    expect(levelOf(renderSeconds(playing, .5)), greaterThan(300));
  });

  test('a new key is heard at once, and lets go of the one before', () {
    final playing = performance([
      line([note(0, 2)]),
    ]);
    renderSeconds(playing, .5);

    playing.transpose(12);
    renderSeconds(playing, .7);
    expect(hertzOf(renderSeconds(playing, .5)), closeTo(882, 6));
    renderSeconds(playing, 1.5);
    expect(levelOf(renderSeconds(playing, .2)), lessThan(5));
  });

  test('drums stay the same in every key', () {
    final playing = performance([
      line([note(0, 4)], sound: InstrumentSound.drumKit),
    ])..transpose(12);
    renderSeconds(playing, .2);

    expect(hertzOf(renderSeconds(playing, .5)), closeTo(441, 6));
  });

  test('an instrument that comes in late plays along from there', () {
    final playing = performance(isComplete: false, [
      line([note(0, 4)]),
    ]);
    expect(levelOf(renderSeconds(playing, 1)), 0);

    playing.bringIn(InstrumentSound.violin, hum);
    renderSeconds(playing, .2);
    expect(levelOf(renderSeconds(playing, .5)), greaterThan(300));
  });

  test('every touch is heard of an instrument that has only one', () {
    for (final touch in Touch.values) {
      final playing = performance([
        line([note(0, 1, touch: touch)]),
      ]);
      renderSeconds(playing, .2);
      expect(
        levelOf(renderSeconds(playing, .2)),
        greaterThan(300),
        reason: touch.name,
      );
    }
  });

  test('a held note follows a swell, and one that fades does not', () {
    double growthOf(InstrumentSound sound) {
      final playing = performance([
        line(
          [note(0, 4, velocity: 60)],
          sound: sound,
          loudness: const [LoudnessPoint(0, 60), LoudnessPoint(3, 75)],
        ),
      ]);
      renderSeconds(playing, .2);
      final before = levelOf(renderSeconds(playing, .2));
      renderSeconds(playing, 2.8);
      return levelOf(renderSeconds(playing, .2)) / before;
    }

    expect(growthOf(InstrumentSound.violin), greaterThan(1.3));
    expect(growthOf(InstrumentSound.piano), closeTo(1, .1));
  });

  test('more parts than a synthesizer has channels are all heard', () {
    final playing = performance([
      for (var part = 0; part < 20; part++)
        line([note(part * .2, part * .2 + .1, key: 60 + part)], part: part),
    ], seconds: 5);

    for (var part = 0; part < 20; part++) {
      final sound = renderSeconds(playing, .2);
      expect(levelOf(sound), greaterThan(200), reason: 'part $part');
    }
  });

  test('a loud band stays under full scale', () {
    final playing = performance([
      for (var part = 0; part < 12; part++)
        line([note(0, 1, velocity: 127, key: 60 + part)], part: part),
    ]);

    final sound = renderSeconds(playing, 1);
    final loudest = sound.fold(0, (most, value) => max(most, value.abs()));
    expect(loudest, inInclusiveRange(25000, 32600));
  });

  test('voices that swell together sound as they do apart', () {
    const loudness = [LoudnessPoint(0, 60), LoudnessPoint(4, 100)];
    final first = note(0, 4, velocity: 60);
    final second = note(2, 4, key: 71);
    final together = performance([
      line([first, second], loudness: loudness),
    ]);
    final apart = performance([
      line([first], loudness: loudness),
      line([second], part: 1, loudness: loudness),
    ]);
    renderSeconds(together, 2.2);
    renderSeconds(apart, 2.2);

    for (var i = 0; i < 60; i++) {
      expect(
        levelOf(renderSeconds(together, .01)),
        closeTo(levelOf(renderSeconds(apart, .01)), 1),
      );
    }
  });
}
