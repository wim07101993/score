import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/playback/compressed_sound_font.dart';

import 'test_sound_font.dart';
import 'test_sounds.dart';

void main() {
  /// Looks like Ogg as far as the reader looks: the last page says how many
  /// samples there are.
  Uint8List oggOf(int number, int frames) => Uint8List.fromList([
    number,
    ...ascii.encode('OggS'),
    0,
    0,
    ...(ByteData(8)..setUint32(0, frames, Endian.little)).buffer.asUint8List(),
    // Odd, so that the next one does not start on an even place.
    for (var i = 0; i < number; i++) ...[9, 9],
  ]);

  test('unpacks every recording and says where it went', () async {
    final font = await readCompressedSoundFont(
      testCompressedSoundFont([oggOf(1, 5000), oggOf(2, 3000)], loopEnd: 2900),
      (ogg, frames) {
        final isFirst = ogg.first == 1;
        expect(ogg, oggOf(ogg.first, isFirst ? 5000 : 3000));
        expect(frames, isFirst ? 5000 : 3000);
        return Float32List(frames)..fillRange(0, frames, isFirst ? .25 : -2);
      },
    );

    final [first, second, ...] = font.sampleHeaders;
    expect((first.start, first.end), (0, 5000));
    expect((first.startLoop, first.endLoop), (1, 2900));
    expect(second.start, greaterThanOrEqualTo(5000 + 46));
    expect(second.end - second.start, 3000);
    expect(second.startLoop - second.start, 1);
    expect(second.endLoop - second.start, 2900);

    final samples = font.waveData;
    expect(samples[0], 8192);
    expect(samples[4999], 8192);
    expect(samples[5000], 0);
    expect(samples[second.start], -32768, reason: 'as loud as it goes');
    expect(samples[second.end - 1], -32768);
  });

  test('a file that is cut off is told', () async {
    final whole = testCompressedSoundFont([oggOf(1, 5000)], loopEnd: 2900);

    await expectLater(
      readCompressedSoundFont(
        Uint8List.sublistView(whole, 0, whole.length ~/ 3),
        (_, frames) => Float32List(frames),
      ),
      throwsA(anything),
    );
  });

  test('says where its recordings come from', () async {
    final file = soundFile();

    final comment = await readSoundFontComment(
      (start, end) async => Uint8List.sublistView(file, start, end),
    );

    expect(comment, testComment);
  });
}
