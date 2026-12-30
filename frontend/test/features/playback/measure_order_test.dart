// Fragments of XML, which need no spaces between them.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/playback/measure_order.dart';

const _open =
    '<barline location="left"><repeat direction="forward"/></barline>';
const _close =
    '<barline location="right"><repeat direction="backward"/></barline>';

String _ending(String numbers, {bool repeats = false}) =>
    '<barline location="left"><ending number="$numbers" type="start"/></barline>'
    '<barline location="right"><ending number="$numbers" type="stop"/>'
    '${repeats ? '<repeat direction="backward"/>' : ''}</barline>';

String _sound(String attributes) =>
    '<direction><direction-type><words/></direction-type><sound $attributes/></direction>';

String _words(String words) =>
    '<direction><direction-type><words>$words</words></direction-type></direction>';

const _rest = '<note><rest/><duration>4</duration><type>whole</type></note>';

/// Has what follows it stand behind the note of its measure.
const _afterNote = _rest;

/// The measures as they are played, numbered from 1.
List<int> _played(List<String> measures) => [
  for (final index in measureOrder(
    parseMusicXml('''
<score-partwise version="4.0">
  <part-list><score-part id="P1"><part-name>Piano</part-name></score-part></part-list>
  <part id="P1">
${[for (final (index, marks) in measures.indexed) '<measure number="${index + 1}">$marks${marks.contains(_rest) ? '' : _rest}</measure>'].join('\n')}
  </part>
</score-partwise>'''),
  ))
    index + 1,
];

void main() {
  test('plays from beginning to end when nothing repeats', () {
    expect(_played(['', '', '']), [1, 2, 3]);
  });

  test('repeats from the opening sign, or else from the start', () {
    expect(_played(['', _open, _close, '']), [1, 2, 3, 2, 3, 4]);
    expect(_played(['', _close, '']), [1, 2, 1, 2, 3]);
  });

  test('a second section without an opening sign starts after the first', () {
    expect(_played([_close, '', _close]), [1, 1, 2, 3, 2, 3]);
  });

  test('repeats as many times as the sign says', () {
    expect(
      _played([
        '<barline location="right"><repeat direction="backward" times="3"/></barline>',
        '',
      ]),
      [1, 1, 1, 2],
    );
  });

  test('takes the ending of each time', () {
    expect(_played([_open, _ending('1', repeats: true), _ending('2'), '']), [
      1,
      2,
      1,
      3,
      4,
    ]);
    expect(_played(['', _ending('1, 2', repeats: true), _ending('3'), '']), [
      1,
      2,
      1,
      2,
      1,
      3,
      4,
    ]);
  });

  test('a repeat after the endings starts again at its first time', () {
    expect(
      _played([
        '',
        _ending('1', repeats: true),
        _ending('2'),
        _open,
        _ending('1', repeats: true),
        _ending('2'),
      ]),
      [1, 2, 1, 3, 4, 5, 4, 6],
    );
  });

  test('da capo al fine goes back once and stops at the fine', () {
    expect(
      _played(['', _sound('fine="yes"'), _sound('dacapo="yes"')]),
      [1, 2, 3, 1, 2],
    );
  });

  test('after a jump repeats are not taken, and the last ending is', () {
    expect(
      _played([
        _open,
        _ending('1', repeats: true),
        _ending('2'),
        _sound('dacapo="yes"'),
      ]),
      [1, 2, 1, 3, 4, 1, 3, 4],
    );
  });

  test('dal segno al coda', () {
    expect(
      _played([
        '',
        _sound('segno="segno"'),
        _sound('tocoda="coda"'),
        _sound('dalsegno="segno"'),
        _sound('coda="coda"'),
      ]),
      [1, 2, 3, 4, 2, 3, 5],
    );
  });

  test('reads the jump from the words when the file has no sound for it', () {
    expect(
      _played(['', _words('Fine'), _words('D.C. al Fine')]),
      [1, 2, 3, 1, 2],
    );
    expect(_played(['', _words('Find peace')]), [1, 2]);
  });

  test('a first ending goes on up to its repeat sign', () {
    expect(
      _played(['', _ending('1'), _close, _ending('2'), '']),
      [1, 2, 3, 1, 4, 5],
    );
  });

  test('a first ending without a second one is for the first time only', () {
    expect(_played(['', _ending('1', repeats: true), '']), [1, 2, 1, 3]);
  });

  test('a first ending of which only the end is written', () {
    const firstStops =
        '<barline location="right"><ending number="1" type="stop"/>'
        '<repeat direction="backward"/></barline>';
    expect(
      _played([
        '',
        firstStops,
        _ending('2'),
        '',
      ]),
      [1, 2, 1, 3, 4],
    );
  });

  test('endings that are not closed stop at the next repeat', () {
    String opened(String number) =>
        '<barline location="left"><ending number="$number" type="start"/>'
        '</barline>';
    expect(
      _played(['', opened('1') + _close, opened('2'), '', _open, _close, '']),
      [1, 2, 1, 3, 4, 5, 6, 5, 6, 7],
    );
  });

  test('the sign next to a jump is not the place it goes to', () {
    const sign = '<direction-type><segno/></direction-type>';
    expect(
      _played([
        '',
        '<direction>$sign</direction>',
        '<direction>$sign<sound dalsegno="segno"/></direction>',
        '',
      ]),
      [1, 2, 3, 2, 3, 4],
    );
  });

  test('a coda sign after the last note is where the jump is from', () {
    const segno =
        '<direction><direction-type><segno/></direction-type></direction>';
    const coda =
        '<direction><direction-type><coda/></direction-type></direction>';
    expect(
      _played([segno, _afterNote + coda, '', _words('D.S. al Coda'), coda]),
      [1, 2, 3, 4, 1, 2, 5],
    );
  });

  test('a sound on its own at a barline is about the measure before it', () {
    expect(
      _played([
        '',
        _sound('segno="segno"'),
        '',
        '<sound tocoda="coda"/>',
        '',
        '<sound dalsegno="segno"/>${_sound('coda="coda"')}',
        '',
      ]),
      [1, 2, 3, 4, 5, 2, 3, 6, 7],
    );
  });
}
