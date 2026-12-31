// Fragments of XML, which need no spaces between them.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// ignore_for_file: prefer_interpolation_to_compose_strings
// ignore_for_file: no_adjacent_strings_in_list

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/playback/timed_score.dart';

const _sixty =
    '<direction><direction-type><words/></direction-type><sound tempo="60"/></direction>';

/// A part with quarter notes of a second each. A quarter is 4 divisions.
TimedScore _time(
  List<String> measures, {
  String tempo = _sixty,
  String partList = '',
}) => timeScore(
  parseMusicXml('''
<score-partwise version="4.0">
  <part-list><score-part id="P1"><part-name>Violin</part-name>$partList</score-part></part-list>
  <part id="P1">
${[for (final (index, content) in measures.indexed) '<measure number="${index + 1}">${index == 0 ? '<attributes><divisions>4</divisions></attributes>$tempo' : ''}$content</measure>'].join('\n')}
  </part>
</score-partwise>'''),
);

String _note(
  String step, {
  int octave = 4,
  int duration = 4,
  String ties = '',
  String notations = '',
}) {
  final type = switch (duration) {
    4 => 'quarter',
    8 => 'half',
    16 => 'whole',
    _ => throw ArgumentError.value(duration),
  };
  return '<note><pitch><step>$step</step><octave>$octave</octave></pitch>'
      '<duration>$duration</duration>$ties<type>$type</type>'
      '<notations>$notations</notations></note>';
}

String _inVoice(int voice, String notes) =>
    notes.replaceAll('<type>', '<voice>$voice</voice><type>');

String _direction(String type) =>
    '<direction><direction-type>$type</direction-type></direction>';

String _dynamics(String mark) => _direction('<dynamics><$mark/></dynamics>');

const _tieStart = '<tie type="start"/>';
const _tieStop = '<tie type="stop"/>';

Matcher _near(double value) => closeTo(value, .001);

void main() {
  test('notes follow the tempo, also where it changes', () {
    final score = _time([
      _note('C') +
          _note('D') +
          '<direction><direction-type><words/></direction-type><sound tempo="120"/></direction>' +
          _note('E') +
          _note('F'),
    ]);

    expect(score.parts.single.notes.map((note) => note.key), [60, 62, 64, 65]);
    expect(score.parts.single.notes.map((note) => note.start), [
      _near(0),
      _near(1),
      _near(2),
      _near(2.5),
    ]);
    expect(score.seconds, _near(3));
  });

  test('a metronome mark sets the tempo where there is no sound for it', () {
    final score = _time(
      [_note('C', duration: 16)],
      tempo: _direction(
        '<metronome><beat-unit>quarter</beat-unit><beat-unit-dot/><per-minute>40</per-minute></metronome>',
      ),
    );

    expect(score.seconds, _near(4));
  });

  test('tied notes sound as one', () {
    final notes = _time([
      _note('C', duration: 16, ties: _tieStart),
      _note('C', ties: _tieStop) + _note('D') + _note('C', duration: 8),
    ]).parts.single.notes;

    expect(notes, hasLength(3));
    expect(notes.first.start, _near(0));
    expect(notes.first.end, inInclusiveRange(4.8, 5));
  });

  test('a tie does not go on over the jump of a repeat', () {
    final notes = _time([
      _note('C', duration: 16, ties: _tieStart) +
          '<barline location="right"><repeat direction="backward"/></barline>',
      _note('C', duration: 16, ties: _tieStop),
    ]).parts.single.notes;

    expect(notes, hasLength(2));
    expect(notes.first.end, _near(4));
    expect(notes.last.start, _near(4));
    expect(notes.last.end, inInclusiveRange(11.8, 12));
  });

  test('a repeated measure sounds again, later', () {
    final score = _time([
      _note('C', duration: 16) +
          '<barline location="right"><repeat direction="backward"/></barline>',
      _note('D', duration: 16),
    ]);

    expect(score.measures.map((measure) => measure.index), [0, 0, 1]);
    final notes = score.parts.single.notes;
    expect(notes.map((note) => note.key), [60, 60, 62]);
    expect(notes.map((note) => note.start), [_near(0), _near(4), _near(8)]);
  });

  test('a transposing instrument sounds at its own pitch', () {
    final score = _time([
      '<attributes><transpose><diatonic>-1</diatonic><chromatic>-2</chromatic></transpose></attributes>'
          '${_note('C', duration: 16)}',
    ]);

    expect(score.parts.single.notes.single.key, 58);
  });

  test('staccato is short, slurred notes run into each other', () {
    final notes = _time([
      _note(
            'C',
            notations: '<articulations><staccato/></articulations>',
          ) +
          _note('D', notations: '<slur type="start" number="1"/>') +
          _note('E', notations: '<slur type="stop" number="1"/>') +
          _note('F'),
    ]).parts.single.notes;

    expect(notes.map((note) => note.touch), [
      Touch.staccato,
      Touch.sustained,
      Touch.legato,
      Touch.sustained,
    ]);
    expect(notes[0].end, _near(.5));
    expect(notes[1].end, greaterThan(notes[2].start));
    expect(notes[2].end, lessThan(notes[3].start));
  });

  test('pizzicato lasts until arco', () {
    final notes = _time([
      _direction('<words>pizz.</words>') +
          _note('C') +
          _note('D') +
          _direction('<words>arco</words>') +
          _note('E') +
          _note('F'),
    ]).parts.single.notes;

    expect(notes.map((note) => note.touch), [
      Touch.pizzicato,
      Touch.pizzicato,
      Touch.sustained,
      Touch.sustained,
    ]);
  });

  test('dynamics set the loudness, and a hairpin leads to the next one', () {
    final part = _time([
      _dynamics('p') +
          _direction('<wedge type="crescendo" number="1"/>') +
          _note('C') +
          _note('D') +
          _direction('<wedge type="stop" number="1"/>') +
          _dynamics('f') +
          _note('E') +
          _note('F'),
    ]).parts.single;

    final [first, second, third, fourth] = [
      for (final note in part.notes) note.velocity,
    ];
    expect(first, lessThan(second));
    expect(second, lessThan(third));
    expect(third, fourth);
    expect(
      part.loudness.map((point) => point.seconds),
      orderedEquals(
        part.loudness.map((point) => point.seconds).toList()..sort(),
      ),
    );
  });

  test('a sforzando is one loud note, not a new loudness', () {
    final notes = _time([
      _note('C') + _note('D') + _dynamics('sfz') + _note('E') + _note('F'),
    ]).parts.single.notes;

    expect(notes[2].velocity, greaterThan(notes[1].velocity));
    expect(notes[3].velocity, notes[1].velocity);
  });

  test('a grace note comes before the beat of its note', () {
    final notes = _time([
      _note('C') +
          '<note><grace/><pitch><step>E</step><octave>4</octave></pitch><type>eighth</type></note>' +
          _note('D') +
          _note('C', duration: 8),
    ]).parts.single.notes;

    expect(notes.map((note) => note.key), [60, 64, 62, 60]);
    expect(notes[1].start, inExclusiveRange(.8, 1));
    expect(notes[2].start, _near(1));
  });

  test('a fermata holds the music', () {
    final score = _time([
      _note('C', duration: 8) +
          _note('D', duration: 8, notations: '<fermata/>'),
    ]);

    expect(score.parts.single.notes.last.start, _near(2));
    expect(score.seconds, greaterThan(5));
  });

  test('the pedal holds notes until it comes up', () {
    final notes = _time([
      _direction('<pedal type="start"/>') +
          _note('C') +
          _note('D') +
          _direction('<pedal type="stop"/>') +
          _note('E', duration: 8),
    ]).parts.single.notes;

    expect(notes[0].end, _near(2));
    expect(notes[1].end, _near(2));
  });

  test('an unpitched note sounds the key of its instrument', () {
    final score = _time(
      [
        '<note><unpitched><display-step>C</display-step><display-octave>5</display-octave></unpitched><duration>16</duration><instrument id="P1-I2"/><type>whole</type></note>',
      ],
      partList:
          '<score-instrument id="P1-I1"><instrument-name>Kick</instrument-name></score-instrument>'
          '<score-instrument id="P1-I2"><instrument-name>Snare</instrument-name></score-instrument>'
          '<midi-instrument id="P1-I1"><midi-unpitched>37</midi-unpitched></midi-instrument>'
          '<midi-instrument id="P1-I2"><midi-unpitched>39</midi-unpitched></midi-instrument>',
    );

    final note = score.parts.single.notes.single;
    expect(note.key, 38);
    expect(note.instrumentId, 'P1-I2');
  });

  test('two voices on the same key together are one note, the longest', () {
    final notes = _time([
      _note('C') +
          _note('D', duration: 8) +
          _note('E') +
          '<backup><duration>16</duration></backup>' +
          _note(
            'C',
            duration: 8,
          ).replaceFirst('<type>', '<voice>2</voice><type>'),
    ]).parts.single.notes;

    expect(notes.map((note) => note.key), [60, 62, 64]);
    expect(notes.first.end, greaterThan(1.8));
  });

  test('a measure without anything written keeps its time', () {
    final score = _time(['', _note('C', duration: 16)]);

    expect(score.parts.single.notes.single.start, _near(4));
  });

  double loudnessAt(TimedPart part, double seconds) {
    final next = part.loudness.indexWhere((point) => point.seconds > seconds);
    if (next < 0) return part.loudness.last.velocity;
    final from = part.loudness[next - 1];
    final to = part.loudness[next];
    return from.velocity +
        (to.velocity - from.velocity) *
            (seconds - from.seconds) /
            (to.seconds - from.seconds);
  }

  test('a sudden dynamic on a barline leaves the measure before it alone', () {
    final part = _time([
      _dynamics('f') + _note('C', duration: 16),
      _dynamics('p') + _note('C', duration: 16),
    ]).parts.single;

    expect(loudnessAt(part, 2), closeTo(94, .1));
    expect(loudnessAt(part, 3.99), closeTo(94, .1));
    expect(loudnessAt(part, 4.01), closeTo(54, .1));
  });

  test('a hairpin that is on both staves counts once', () {
    String both(String type) =>
        _direction('<wedge type="$type" number="1"/>') +
        _direction('<wedge type="$type" number="2"/>');
    final part = _time([
      both('crescendo') +
          _note('C', duration: 8) +
          both('stop') +
          _note('C', duration: 8),
    ]).parts.single;

    expect(loudnessAt(part, 3), closeTo(74 + 18, .1));
  });

  test('drums without a key are known by their place on the staff', () {
    String drum(String step, int octave) =>
        '<note><unpitched><display-step>$step</display-step>'
        '<display-octave>$octave</display-octave></unpitched>'
        '<duration>8</duration><type>half</type></note>';
    final notes = _time(
      [drum('F', 4) + drum('C', 5)],
      partList:
          '<score-instrument id="I"><instrument-name>Drumset'
          '</instrument-name></score-instrument><midi-instrument id="I">'
          '<midi-channel>10</midi-channel></midi-instrument>',
    ).parts.single.notes;

    expect(notes.map((note) => note.key), [36, 38]);
  });

  test('a pedal that is never released is not held', () {
    final first = _time([
      _direction('<pedal type="start"/>') +
          _note('C') +
          _note('D') +
          _note('E', duration: 8),
      _note('F', duration: 16),
    ]).parts.single.notes.first;

    expect(first.end, lessThan(1.1));
  });

  test('slurred notes let go when the pedal changes', () {
    String slur(String type) => '<slur type="$type" number="1"/>';
    final notes = _time([
      _direction('<pedal type="start"/>') +
          _note('C', duration: 16, notations: slur('start')),
      _direction('<pedal type="change"/>') + _note('E', duration: 16),
      _direction('<pedal type="change"/>') +
          _note('G', duration: 16, notations: slur('stop')),
      _direction('<pedal type="stop"/>') + _note('C', duration: 16),
    ]).parts.single.notes;

    expect(notes.take(3).map((note) => note.end), [
      closeTo(4, .06),
      closeTo(8, .06),
      closeTo(12, .06),
    ]);
  });

  test('a pedal released on the barline of a repeat comes up there', () {
    final notes = _time([
      _note('A', duration: 16),
      _direction('<pedal type="start"/>') +
          _note('C', duration: 16) +
          _direction('<pedal type="stop"/>') +
          '<barline location="right"><repeat direction="backward"/></barline>',
      _note('F', duration: 16),
    ]).parts.single.notes;

    expect(notes[1].key, 60);
    expect(notes[1].end, closeTo(8, .2));
  });

  test('a tie goes on when another voice strikes the same key', () {
    final notes = _time([
      _note('C', duration: 16, ties: _tieStart) +
          '<backup><duration>8</duration></backup>' +
          _inVoice(2, _note('C', duration: 8)),
      _note('C', duration: 16, ties: _tieStop),
    ]).parts.single.notes;

    expect(notes.map((note) => note.start), [_near(0), _near(2)]);
    expect(notes.last.end, closeTo(8, .2));
  });

  test('a tie goes on over a repeat when its other half is there', () {
    final notes = _time([
      _note('C', duration: 16, ties: _tieStop),
      _note('C', duration: 16, ties: _tieStart) +
          '<barline location="right"><repeat direction="backward"/></barline>',
      _note('G', duration: 16),
    ]).parts.single.notes;

    expect(
      [
        for (final note in notes)
          if (note.key == 60) note.start,
      ],
      [_near(0), _near(4), _near(12)],
    );
  });

  test('grace notes at the very start come before the first beat', () {
    const grace =
        '<note><grace/><pitch><step>B</step><octave>4</octave></pitch>'
        '<type>eighth</type></note>';
    final score = _time([grace + _note('C', duration: 16)]);
    final notes = score.parts.single.notes;

    expect(notes.first.start, _near(0));
    expect(notes.last.start, _near(.09));
    expect(score.measures.single.start, _near(.09));
  });

  test('a held note is not cut short by another voice on the same key', () {
    final notes = _time([
      _note('C', duration: 16) +
          '<backup><duration>16</duration></backup>' +
          _inVoice(2, _note('E') + _note('C') + _note('E', duration: 8)),
    ]).parts.single.notes.where((note) => note.key == 60);

    expect(notes.map((note) => note.start), [_near(0), _near(1)]);
    expect(notes.first.end, _near(1));
    expect(notes.last.end, greaterThan(3.5));
  });
}
