import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/playback/playable_instrument.dart';

import 'test_sound_font.dart';

void main() {
  const clickToStart = 500;

  /// The tone in two recordings of the same length.
  Uint8List soundFileOf(Uint8List head, Int16List tone, Uint8List tail) {
    final half = tone.length ~/ 2;
    final header = utf8.encode(
      jsonEncode({
        'format': 1,
        'credits': <Object>[],
        'gain': .5,
        'head': head.length,
        'tail': tail.length,
        'totalFrames': tone.length,
        'clickToStart': clickToStart,
        'samples': [
          {'position': 0, 'frames': half, 'offset': 0, 'length': 3},
          {'position': half, 'frames': half, 'offset': 3, 'length': 2},
        ],
      }),
    );
    return Uint8List.fromList([
      ...ascii.encode('SNDS'),
      ...(ByteData(
        4,
      )..setUint32(0, header.length, Endian.little)).buffer.asUint8List(),
      ...header,
      ...head,
      ...tail,
      ...[1, 1, 1],
      ...[2, 2],
    ]);
  }

  test(
    'puts every recording in its place, whatever the decoder delays',
    () async {
      final (head, tone, tail) = testSoundFontParts();
      final half = tone.length ~/ 2;

      final instrument = await readPlayableInstrument(
        soundFileOf(head, tone, tail),
        (mp3, frames) async {
          final isFirst = mp3.length == 3;
          expect(mp3, isFirst ? [1, 1, 1] : [2, 2]);
          final delay = isFirst ? 1105 : 0;
          final from = isFirst ? 0 : half;
          final recording = Float32List(
            min(frames, delay + clickToStart + half + 1000),
          );
          recording[delay] = -.9;
          for (var i = 0; i < half; i++) {
            recording[delay + clickToStart + i] = tone[from + i] / 32767;
          }
          return recording;
        },
      );

      expect(instrument.gain, .5);
      final samples = instrument.font.waveData;
      for (var i = 0; i < tone.length; i++) {
        expect(samples[i], tone[i], reason: 'sample $i');
      }
    },
  );
}
