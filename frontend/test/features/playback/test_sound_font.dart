import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// The samples in [testSoundFont] are this many hertz when the key is an A4.
const testToneHertz = 441.0;

const _frames = 8000;

final testTone = Int16List.fromList([
  for (var i = 0; i < _frames; i++)
    if (i < _frames - 100) (sin(2 * pi * i / 100) * 12000).round() else 0,
]);

/// A sound font with one instrument, which hums an even tone for as long as a
/// key is down. [reverb] is how much the room does, in tenths of a percent.
ByteData testSoundFont({int reverb = 0}) => _soundFont(
  reverb: reverb,
  recordings: testTone.buffer.asUint8List(),
  headers: [
    (start: 0, end: _frames - 100, loopStart: 1000, loopEnd: 7000, type: 1),
  ],
);

/// The same, with [recordings] that are compressed. Every one loops from its
/// second sample to its [loopEnd]th.
Uint8List testCompressedSoundFont(
  List<Uint8List> recordings, {
  required int loopEnd,
}) {
  var at = 0;
  return _soundFont(
    recordings: [for (final recording in recordings) ...recording],
    headers: [
      for (final recording in recordings)
        (
          start: at,
          end: at += recording.length,
          loopStart: 1,
          loopEnd: loopEnd,
          type: 0x11,
        ),
    ],
  ).buffer.asUint8List();
}

ByteData _soundFont({
  required List<int> recordings,
  int reverb = 0,
  required List<({int start, int end, int loopStart, int loopEnd, int type})>
  headers,
}) {
  Uint8List u16(List<int> values) =>
      Uint16List.fromList(values).buffer.asUint8List();
  Uint8List u32(List<int> values) =>
      Uint32List.fromList(values).buffer.asUint8List();
  List<int> name(String text) => [
    ...ascii.encode(text),
    ...List.filled(20 - text.length, 0),
  ];
  List<int> chunk(String id, List<int> content) => [
    ...ascii.encode(id),
    ...u32([content.length]),
    ...content,
    if (content.length.isOdd) 0,
  ];

  const sampleModes = 54;
  const sampleId = 53;
  const reverbSend = 16;
  const instrument = 41;
  final info = chunk('LIST', [
    ...ascii.encode('INFO'),
    ...chunk('ifil', u16([2, 1])),
    ...chunk('isng', ascii.encode('EMU8000\x00')),
    ...chunk('INAM', ascii.encode('Test\x00\x00')),
  ]);
  final records = chunk('LIST', [
    ...ascii.encode('pdta'),
    ...chunk('phdr', [
      ...name('Hum'),
      ...u16([0, 0, 0]),
      ...u32([0, 0, 0]),
      ...name('EOP'),
      ...u16([0, 0, 1]),
      ...u32([0, 0, 0]),
    ]),
    ...chunk('pbag', u16([0, 0, 1, 0])),
    ...chunk('pmod', List.filled(10, 0)),
    ...chunk('pgen', u16([instrument, 0, 0, 0])),
    ...chunk('inst', [
      ...name('Hum'),
      ...u16([0]),
      ...name('EOI'),
      ...u16([1]),
    ]),
    ...chunk('ibag', u16([0, 0, 3, 0])),
    ...chunk('imod', List.filled(10, 0)),
    ...chunk(
      'igen',
      u16([reverbSend, reverb, sampleModes, 1, sampleId, 0, 0, 0]),
    ),
    ...chunk('shdr', [
      for (final header in headers) ...[
        ...name('Hum'),
        ...u32([header.start, header.end]),
        ...u32([header.loopStart, header.loopEnd, 44100]),
        69,
        0,
        ...u16([0, header.type]),
      ],
      ...name('EOS'),
      ...List.filled(26, 0),
    ]),
  ]);
  final samples = chunk('LIST', [
    ...ascii.encode('sdta'),
    ...chunk('smpl', recordings),
  ]);
  return ByteData.sublistView(
    Uint8List.fromList(
      chunk('RIFF', [...ascii.encode('sfbk'), ...info, ...samples, ...records]),
    ),
  );
}
