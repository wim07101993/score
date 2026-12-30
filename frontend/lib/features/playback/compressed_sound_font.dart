import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dart_melty_soundfont/soundfont.dart';

/// Turns one Ogg Vorbis recording of one channel into its [frames] samples.
typedef DecodeVorbis = FutureOr<Float32List> Function(
  Uint8List ogg,
  int frames,
);

/// Reads an SF3 file: a sound font of which every recording is Ogg Vorbis.
///
/// The synthesizer reads sound fonts that are not compressed (SF2), so this
/// writes one with the recordings unpacked.
Future<SoundFont> readCompressedSoundFont(
  Uint8List file,
  DecodeVorbis decode,
) async {
  final data = ByteData.sublistView(file);
  final lists = {
    for (final (id: _, :start, :end) in _chunks(data, 12, file.length))
      _id(data, start): (start: start, end: end),
  };
  final recordings = lists['sdta']!;
  final parameters = lists['pdta']!;
  final packed = _chunks(
    data,
    recordings.start + 4,
    recordings.end,
  ).firstWhere((chunk) => chunk.id == 'smpl');
  final headers = _chunks(
    data,
    parameters.start + 4,
    parameters.end,
  ).firstWhere((chunk) => chunk.id == 'shdr');

  final samples = <_Sample>[];
  var at = 0;
  // The last header only says that there are no more.
  for (
    var header = headers.start;
    header < headers.end - _headerBytes;
    header += _headerBytes
  ) {
    if (data.getUint16(header + _type, Endian.little) & _compressed == 0) {
      throw const FormatException('A recording is not compressed.');
    }
    final ogg = Uint8List.sublistView(
      file,
      packed.start + data.getUint32(header + _start, Endian.little),
      packed.start + data.getUint32(header + _end, Endian.little),
    );
    final frames = _framesIn(ogg);
    samples.add((header: header, ogg: ogg, position: at, frames: frames));
    at += frames + _silenceBetween;
  }

  final before = recordings.start - 8;
  final unpackedBytes = at * 2;
  final after = Uint8List.fromList(
    Uint8List.sublistView(file, recordings.end),
  );
  final afterData = ByteData.sublistView(after);
  for (final (:header, ogg: _, :position, :frames) in samples) {
    final moved = header - recordings.end;
    void add(int field, int most) => afterData.setUint32(
      moved + field,
      position +
          afterData.getUint32(moved + field, Endian.little).clamp(0, most),
      Endian.little,
    );
    afterData
      ..setUint32(moved + _start, position, Endian.little)
      ..setUint32(moved + _end, position + frames, Endian.little)
      ..setUint16(
        moved + _type,
        data.getUint16(header + _type, Endian.little) & ~_compressed,
        Endian.little,
      );
    add(_loopStart, frames);
    add(_loopEnd, frames);
  }

  const listHeader = 20;
  final font = Uint8List(before + listHeader + unpackedBytes + after.length)
    ..setRange(0, before, file)
    ..setAll(before, ascii.encode('LIST'))
    ..setAll(before + 8, ascii.encode('sdtasmpl'))
    ..setAll(before + listHeader + unpackedBytes, after);
  final fontData = ByteData.sublistView(font)
    ..setUint32(4, font.length - 8, Endian.little)
    ..setUint32(before + 4, 12 + unpackedBytes, Endian.little)
    ..setUint32(before + 16, unpackedBytes, Endian.little);

  Future<void> unpack(_Sample sample) async {
    final recording = await decode(sample.ogg, sample.frames);
    final start = before + listHeader + sample.position * 2;
    for (var i = 0; i < sample.frames && i < recording.length; i++) {
      fontData.setInt16(
        start + i * 2,
        (recording[i] * 32767).round().clamp(-32768, 32767),
        Endian.little,
      );
    }
  }

  const atOnce = 8;
  for (var i = 0; i < samples.length; i += atOnce) {
    await Future.wait(samples.skip(i).take(atOnce).map(unpack));
  }
  return SoundFont.fromByteData(fontData);
}

typedef _Sample = ({int header, Uint8List ogg, int position, int frames});

/// Where in the header of a recording things are.
const _headerBytes = 46;
const _start = 20;
const _end = 24;
const _loopStart = 28;
const _loopEnd = 32;
const _type = 44;

/// What the type of a recording that is compressed has set.
const _compressed = 0x10;

/// A synthesizer reads a little past the end of a recording.
const _silenceBetween = 64;

Iterable<({String id, int start, int end})> _chunks(
  ByteData data,
  int start,
  int end,
) sync* {
  var at = start;
  while (at + 8 <= end) {
    final size = data.getUint32(at + 4, Endian.little);
    yield (id: _id(data, at), start: at + 8, end: at + 8 + size);
    at += 8 + size + size % 2;
  }
}

String _id(ByteData data, int at) =>
    ascii.decode(Uint8List.sublistView(data, at, at + 4));

/// How many samples are in [ogg]: its last page says so.
int _framesIn(Uint8List ogg) {
  for (var at = ogg.length - 14; at >= 0; at--) {
    if (ogg[at] == 0x4f &&
        ogg[at + 1] == 0x67 &&
        ogg[at + 2] == 0x67 &&
        ogg[at + 3] == 0x53) {
      return ByteData.sublistView(ogg).getUint32(at + 6, Endian.little);
    }
  }
  throw const FormatException('A recording is not Ogg Vorbis.');
}

/// What a sound font says about where it comes from.
///
/// [read] gives the bytes from one place up to another, so that the recordings
/// do not have to be read for it.
Future<String> readSoundFontComment(
  Future<Uint8List> Function(int start, int end) read,
) async {
  const listAt = 12;
  const chunksAt = listAt + 12;
  final start = ByteData.sublistView(await read(0, chunksAt));
  final end = listAt + 8 + start.getUint32(listAt + 4, Endian.little);
  final info = await read(chunksAt, end);
  for (final chunk in _chunks(ByteData.sublistView(info), 0, info.length)) {
    if (chunk.id != 'ICMT') continue;
    final text = utf8.decode(
      Uint8List.sublistView(info, chunk.start, chunk.end),
    );
    return text.replaceAll('\x00', '');
  }
  return '';
}
