import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// The samples in [testSoundFont] are this many hertz when the key is an A4.
const testToneHertz = 441.0;

const _frames = 8000;

/// A sound font with one instrument, which hums an even tone for as long as a
/// key is down. Split where the recordings go, as a sound file is.
(Uint8List head, Int16List tone, Uint8List tail) testSoundFontParts() {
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
  ];

  final tone = Int16List.fromList([
    for (var i = 0; i < _frames; i++)
      if (i < _frames - 100) (sin(2 * pi * i / 100) * 12000).round() else 0,
  ]);
  const sampleModes = 54;
  const sampleId = 53;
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
    ...chunk('ibag', u16([0, 0, 2, 0])),
    ...chunk('imod', List.filled(10, 0)),
    ...chunk('igen', u16([sampleModes, 1, sampleId, 0, 0, 0])),
    ...chunk('shdr', [
      ...name('Hum'),
      ...u32([0, _frames - 100, 1000, 7000, 44100]),
      69,
      0,
      ...u16([0, 1]),
      ...name('EOS'),
      ...List.filled(26, 0),
    ]),
  ]);
  const toneBytes = _frames * 2;
  final samples = [
    ...ascii.encode('LIST'),
    ...u32([12 + toneBytes]),
    ...ascii.encode('sdtasmpl'),
    ...u32([toneBytes]),
  ];
  return (
    Uint8List.fromList([
      ...ascii.encode('RIFF'),
      ...u32([4 + info.length + samples.length + toneBytes + records.length]),
      ...ascii.encode('sfbk'),
      ...info,
      ...samples,
    ]),
    tone,
    Uint8List.fromList(records),
  );
}

ByteData testSoundFont() {
  final (head, tone, tail) = testSoundFontParts();
  return ByteData.sublistView(
    Uint8List.fromList([...head, ...tone.buffer.asUint8List(), ...tail]),
  );
}
