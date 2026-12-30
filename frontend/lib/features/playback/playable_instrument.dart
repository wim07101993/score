import 'dart:convert';
import 'dart:typed_data';

import 'package:dart_melty_soundfont/soundfont.dart';

/// Turns one mono mp3 into samples at 44.1 kHz, and at most [frames] of them.
typedef DecodeMp3 = Future<Float32List> Function(Uint8List mp3, int frames);

class const PlayableInstrument({
  required final SoundFont font,

  /// How much louder or softer than it was recorded, so that it sounds as loud
  /// as the other instruments.
  required final double gain,
});

/// Where to look for the click that marks the start of every recording.
const _clickWindow = 2646;

/// What decoders put before and after the sound itself, at most.
const _decoderDelay = 1600;
const _decoderPadding = 4608;

/// Reads a sound file, which scripts/sounds/build.py makes: a sound font
/// without its recordings, and those as mp3.
Future<PlayableInstrument> readPlayableInstrument(
  Uint8List file,
  DecodeMp3 decode,
) async {
  const headerAt = 8;
  final headerLength = ByteData.sublistView(file).getUint32(4, Endian.little);
  final fontAt = headerAt + headerLength;
  final header = jsonDecode(
    utf8.decode(Uint8List.sublistView(file, headerAt, fontAt)),
  ) as Map<String, Object?>;
  final head = header['head']! as int;
  final tail = header['tail']! as int;
  final totalFrames = header['totalFrames']! as int;
  final clickToStart = header['clickToStart']! as int;
  final recordingsAt = fontAt + head + tail;

  final font = Uint8List(head + totalFrames * 2 + tail)
    ..setRange(0, head, file, fontAt);
  font.setRange(font.length - tail, font.length, file, fontAt + head);
  final fontData = ByteData.sublistView(font);

  Future<void> putInPlace(Map<String, Object?> sample) async {
    final position = sample['position']! as int;
    final frames = sample['frames']! as int;
    final recordingAt = recordingsAt + (sample['offset']! as int);
    final recording = await decode(
      Uint8List.sublistView(
        file,
        recordingAt,
        recordingAt + (sample['length']! as int),
      ),
      frames + _clickWindow + _decoderDelay + _decoderPadding,
    );
    // Every decoder adds a delay of its own, and the click shows how much.
    var click = 0;
    for (var i = 0; i < _clickWindow && i < recording.length; i++) {
      if (recording[i].abs() > recording[click].abs()) click = i;
    }
    final start = click + clickToStart;
    for (var i = 0; i < frames && start + i < recording.length; i++) {
      fontData.setInt16(
        head + (position + i) * 2,
        (recording[start + i] * 32767).round().clamp(-32768, 32767),
        Endian.little,
      );
    }
  }

  const atOnce = 8;
  final samples = (header['samples']! as List).cast<Map<String, Object?>>();
  for (var i = 0; i < samples.length; i += atOnce) {
    await Future.wait(samples.skip(i).take(atOnce).map(putInPlace));
  }
  return PlayableInstrument(
    font: SoundFont.fromByteData(fontData),
    gain: (header['gain']! as num).toDouble(),
  );
}
