import 'dart:math';

import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/measure_order.dart';
import 'package:songbird_score/songbird_score.dart';

enum Touch() {
  sustained,
  legato,
  staccato,
  pizzicato,
}

/// A note as it is heard: every time in seconds from the start of the music.
class TimedNote({
  /// The MIDI key, as it sounds.
  required final int key,
  required final double start,
  required var double end,

  /// How loud, as a MIDI velocity.
  required final int velocity,
  required final Touch touch,

  /// Which instrument of the part, where the file says so.
  final String? instrumentId,
});

/// How loud a part plays at one moment. In between two of these it changes
/// evenly; a sudden change is two of them at the same time.
class const LoudnessPoint(final double seconds, final double velocity);

class const TimedPart({
  required final List<TimedNote> notes,
  required final List<LoudnessPoint> loudness,
});

/// One time a measure is played: a repeated measure has several.
class const TimedMeasure({
  required final int index,
  required final double start,
  required final double end,
});

class const TimedScore({
  required final List<TimedMeasure> measures,

  /// In the order of the parts of the score.
  required final List<TimedPart> parts,
}) {
  double get seconds => measures.isEmpty ? 0 : measures.last.end;
}

const _defaultTempo = 92.0;
const _defaultVelocity = 74.0;

/// How much slower time runs under a fermata.
const _fermataStretch = 1.75;

const _graceSeconds = 0.09;

/// How far a slurred note runs into the next one.
const _legatoOverlap = 0.05;

const _d4 = Pitch(Step.d, 4);

/// The keys of the drums by where they are usually written on the staff, from
/// the space under it (D4) up.
const _drumsFromD4Up = [
  44, // pedal hi-hat
  35, // second bass drum
  36, // bass drum
  41, // low floor tom
  43, // floor tom
  45, // low tom
  38, // snare drum
  47, // middle tom
  50, // high tom
  51, // ride cymbal
  42, // hi-hat
  49, // crash cymbal
  57, // second crash cymbal
];

TimedScore timeScore(Score score) {
  final written = _WrittenTime(score);
  final measures = <TimedMeasure>[];
  // Grace notes at the very start come before the first beat, which is as much
  // later.
  var start = _graceSeconds * _mostGraceNotesAtStart(score);
  for (final index in measureOrder(score)) {
    final end =
        start +
        written.secondsAt(written.measureStarts[index + 1]) -
        written.secondsAt(written.measureStarts[index]);
    measures.add(TimedMeasure(index: index, start: start, end: end));
    start = end;
  }
  return TimedScore(
    measures: measures,
    parts: [
      for (final part in score.parts)
        _PartTimer(part, written).playedThrough(measures),
    ],
  );
}

/// Of the voices, as they play theirs at the same time.
int _mostGraceNotesAtStart(Score score) {
  final counts = <(int part, int staff, int voice), int>{};
  for (final (index, part) in score.parts.indexed) {
    final first = part.measures.firstOrNull;
    if (first == null) continue;
    for (final chord in first.events.whereType<Chord>()) {
      if (!chord.isGrace || chord.cue || !chord.position.isZero) continue;
      counts.update(
        (index, chord.staff, chord.voice),
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
  }
  return counts.values.fold(0, max);
}

/// The music as it is written, from the first measure to the last without any
/// repeat. Positions are in whole notes.
class _WrittenTime(Score score) {
  this {
    final measureCount = score.parts.fold(
      0,
      (most, part) => max(most, part.measures.length),
    );
    final contexts = [
      for (final part in score.parts) part.contextsPerMeasure(),
    ];
    for (var index = 0; index < measureCount; index++) {
      var length = Fraction.zero;
      for (final part in score.parts) {
        if (index >= part.measures.length) continue;
        final written = part.measures[index].writtenDuration;
        if (written > length) length = written;
      }
      if (length.isZero) {
        length = contexts
            .firstWhere((measures) => index < measures.length)[index]
            .time
            .measureDuration;
      }
      measureStarts.add(measureStarts.last + length.toDouble());
    }

    final tempos = <double, double>{};
    final held = <(double, double)>[];
    for (final part in score.parts) {
      for (final (index, measure) in part.measures.indexed) {
        for (final event in measure.events) {
          final at = measureStarts[index] + event.position.toDouble();
          if (event is Direction) {
            final tempo =
                event.sound?.tempo ??
                event.types
                    .whereType<MetronomeDirection>()
                    .map(_quartersPerMinute)
                    .nonNulls
                    .firstOrNull;
            if (tempo != null && tempo > 0) tempos[at] = tempo;
          }
          final fermatas = switch (event) {
            Chord() => event.fermatas,
            Rest() => event.fermatas,
            _ => const <Fermata>[],
          };
          if (fermatas.isNotEmpty) {
            held.add((at, at + event.duration.toDouble()));
          }
        }
      }
    }

    final changes = <double>{
      0,
      ...tempos.keys,
      for (final (from, to) in held) ...[from, to],
    }.toList()..sort();
    var tempo = _defaultTempo;
    var seconds = 0.0;
    for (final (index, at) in changes.indexed) {
      if (index > 0) {
        final before = _stretches.last;
        seconds += (at - before.from) * before.secondsPerWhole;
      }
      tempo = tempos[at] ?? tempo;
      final isHeld = held.any((span) => at >= span.$1 && at < span.$2);
      _stretches.add((
        from: at,
        seconds: seconds,
        secondsPerWhole: 240 / tempo * (isHeld ? _fermataStretch : 1),
      ));
    }
  }

  /// Where every measure starts, and where the last one ends.
  final measureStarts = <double>[0];

  /// The stretches of music that keep one speed.
  final _stretches =
      <({double from, double seconds, double secondsPerWhole})>[];

  double secondsAt(double position) {
    final stretch = _stretches.lastWhere(
      (stretch) => stretch.from <= position,
      orElse: () => _stretches.first,
    );
    return stretch.seconds +
        (position - stretch.from) * stretch.secondsPerWhole;
  }

  static double? _quartersPerMinute(MetronomeDirection mark) {
    final perMinute = mark.perMinute;
    if (perMinute == null) return null;
    final beat = RhythmicDuration(mark.beatUnit, dots: mark.beatUnitDots);
    return perMinute * beat.value.toDouble() * 4;
  }
}

class _PartTimer(final Part part, final _WrittenTime written) {
  this {
    _readDirections();
    _readSlurs();
    _forgetUnreleasedPedal();
  }

  /// At positions in the written music.
  final _loudness = <({double at, double velocity})>[
    (at: 0, velocity: _defaultVelocity),
  ];
  final _accents = <double>{};
  final _pizzicato = <({double at, bool isOn})>[];
  final _pedal = <({double at, bool isDown})>[];

  late final _isDrumKit = instrumentSoundOf(part) == InstrumentSound.drumKit;

  /// Chords slurred to the one after them, and to the one before them.
  final _slurredOn = Set<Chord>.identity();
  final _slurredFrom = Set<Chord>.identity();

  double _positionOf(int measure, MusicalEvent event) =>
      written.measureStarts[measure] + event.position.toDouble();

  void _readDirections() {
    final marks = <({double at, double velocity})>[];
    // A piano part often has the same one on both staves.
    final hairpins = <({double from, double to, bool isLouder})>{};
    final open = <int, ({double from, bool isLouder})>{};
    for (final (index, measure) in part.measures.indexed) {
      for (final event in measure.eventsInOrder.whereType<Direction>()) {
        final at = _positionOf(index, event);
        var isMarked = false;
        for (final type in event.types) {
          switch (type) {
            case DynamicsDirection(:final marks) when marks.isNotEmpty:
              isMarked = true;
            case WedgeDirection(type: WedgeType.stop, :final number):
              final start = open.remove(number);
              if (start != null) {
                hairpins.add((
                  from: start.from,
                  to: at,
                  isLouder: start.isLouder,
                ));
              }
            case WedgeDirection(
              type: WedgeType.crescendo || WedgeType.diminuendo,
              :final number,
            ):
              open[number] = (
                from: at,
                isLouder: type.type == WedgeType.crescendo,
              );
            case PedalDirection(:final type):
              switch (type) {
                case PedalType.start || PedalType.resume:
                  _pedal.add((at: at, isDown: true));
                case PedalType.stop || PedalType.discontinue:
                  _pedal.add((at: at, isDown: false));
                case PedalType.change:
                  _pedal
                    ..add((at: at, isDown: false))
                    ..add((at: at, isDown: true));
                case PedalType.sostenuto || PedalType.pedalContinue:
              }
            case WordsDirection(:final text):
              final word = text.trim().toLowerCase();
              if (word.startsWith('pizz')) {
                _pizzicato.add((at: at, isOn: true));
              } else if (word.startsWith('arco')) {
                _pizzicato.add((at: at, isOn: false));
              }
            default:
          }
          if (type is! DynamicsDirection) continue;
          for (final mark in type.marks) {
            final velocity = _velocityOf(mark);
            if (velocity != null) marks.add((at: at, velocity: velocity));
            if (_isAccent(mark)) _accents.add(at);
          }
        }
        final sound = event.sound;
        if (sound?.pizzicato case final isOn?) {
          _pizzicato.add((at: at, isOn: isOn));
        }
        // A percentage of a forte, which MusicXML puts at 90.
        if (sound?.dynamics case final dynamics? when !isMarked) {
          marks.add((at: at, velocity: (dynamics * .9).clamp(1, 127)));
        }
      }
    }

    final changes = <(double, int, void Function())>[
      for (final mark in marks)
        (
          mark.at,
          0,
          () => _loudness
            ..add((at: mark.at, velocity: _loudness.last.velocity))
            ..add(mark),
        ),
      for (final hairpin in hairpins)
        (
          hairpin.from,
          1,
          () {
            final before = _loudness.last.velocity;
            // Runs to the mark it leads up to, which may stand on the next
            // beat rather than at the point itself.
            final goal = marks
                .where(
                  (mark) =>
                      mark.at >= hairpin.to - .01 &&
                      mark.at <= hairpin.to + .25,
                )
                .map((mark) => mark.velocity)
                .where(
                  (goal) => hairpin.isLouder ? goal > before : goal < before,
                )
                .firstOrNull;
            _loudness
              ..add((at: hairpin.from, velocity: before))
              ..add((
                at: hairpin.to,
                velocity:
                    goal ??
                    (before + (hairpin.isLouder ? 18 : -16)).clamp(30, 118),
              ));
          },
        ),
    ];
    changes.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2 - b.$2);
    for (final (_, _, apply) in changes) {
      apply();
    }
    // A mark inside a hairpin leaves a point behind the one before it.
    for (var index = 1; index < _loudness.length; index++) {
      final before = _loudness[index - 1].at;
      if (_loudness[index].at < before) {
        _loudness[index] = (at: before, velocity: _loudness[index].velocity);
      }
    }
  }

  /// "Ped." that is not released before the next one asks for the pedal, but
  /// does not say for how long.
  void _forgetUnreleasedPedal() {
    // At one moment, what comes up goes first.
    _pedal.sort(
      (a, b) => a.at != b.at
          ? a.at.compareTo(b.at)
          : (a.isDown ? 1 : 0) - (b.isDown ? 1 : 0),
    );
    for (var index = _pedal.length - 1; index >= 0; index--) {
      final isReleased = _pedal.elementAtOrNull(index + 1)?.isDown == false;
      if (_pedal[index].isDown && !isReleased) _pedal.removeAt(index);
    }
  }

  static double? _velocityOf(DynamicMark mark) => switch (mark) {
    .pppppp || .ppppp || .pppp => 24,
    .ppp => 30,
    .pp || .sfpp => 40,
    .p || .fp || .sfp || .sfzp => 54,
    .mp => 66,
    .mf => 78,
    .f || .pf => 94,
    .ff => 108,
    .fff => 118,
    .ffff || .fffff || .ffffff => 124,
    .n => 12,
    .sf || .sfz || .sffz || .fz || .rf || .rfz => null,
  };

  static bool _isAccent(DynamicMark mark) => switch (mark) {
    .sf || .sfz || .sffz || .fz || .rf || .rfz => true,
    .fp || .sfp || .sfpp || .sfzp => true,
    _ => false,
  };

  void _readSlurs() {
    final slurs = part.spanners.whereType<Slur>().toList();
    if (slurs.isEmpty) return;
    final positions = Map<MusicalEvent, double>.identity();
    for (final (index, measure) in part.measures.indexed) {
      for (final chord in measure.events.whereType<Chord>()) {
        positions[chord] = _positionOf(index, chord);
      }
    }
    for (final slur in slurs) {
      final from = positions[slur.start];
      final to = positions[slur.end];
      if (from == null || to == null) continue;
      for (final MapEntry(key: chord, value: at) in positions.entries) {
        if (chord is! Chord || chord.voice != slur.start.voice) continue;
        if (at >= from && at < to) _slurredOn.add(chord);
        if (at > from && at <= to) _slurredFrom.add(chord);
      }
    }
  }

  double _velocityAt(double position) {
    final next = _loudness.indexWhere((point) => point.at > position);
    if (next < 0) return _loudness.last.velocity;
    final from = _loudness[next - 1];
    final to = _loudness[next];
    final part = (position - from.at) / (to.at - from.at);
    return from.velocity + (to.velocity - from.velocity) * part;
  }

  TimedPart playedThrough(List<TimedMeasure> measures) {
    final contexts = part.contextsPerMeasure();
    final notes = <TimedNote>[];
    final loudness = <LoudnessPoint>[];
    final pedal = <({double at, bool isDown})>[];
    // What a tie can go on from.
    final tied = <(int staff, int voice, int key), TimedNote>{};

    for (final visit in measures) {
      if (visit.index >= part.measures.length) continue;

      final measure = part.measures[visit.index];
      final measureStart = written.measureStarts[visit.index];
      final measureEnd = written.measureStarts[visit.index + 1];
      final shift = visit.start - written.secondsAt(measureStart);
      double playedAt(double position) => written.secondsAt(position) + shift;

      loudness.add(LoudnessPoint(visit.start, _velocityAt(measureStart)));
      for (final point in _loudness) {
        if (point.at < measureStart || point.at >= measureEnd) continue;
        loudness.add(LoudnessPoint(playedAt(point.at), point.velocity));
      }
      // What it has become by the barline, as a repeat may go elsewhere there.
      loudness.add(
        LoudnessPoint(
          visit.end,
          _velocityAt(max(measureStart, measureEnd - 1e-6)),
        ),
      );
      for (final change in _pedal) {
        // A release on the barline belongs to the measure before it.
        final isInMeasure = change.isDown
            ? change.at < measureEnd
            : change.at <= measureEnd;
        if (change.at < measureStart || !isInMeasure) continue;
        pedal.add((at: playedAt(change.at), isDown: change.isDown));
      }

      final chords = measure.eventsInOrder.whereType<Chord>().toList();
      for (final (index, chord) in chords.indexed) {
        if (chord.cue) continue;
        final position = _positionOf(visit.index, chord);
        var start = playedAt(position);
        final writtenEnd = playedAt(position + chord.duration.toDouble());
        var end = writtenEnd;

        final isStaccato = chord.articulations.any(
          (mark) =>
              mark == Articulation.staccato ||
              mark == Articulation.staccatissimo ||
              mark == Articulation.spiccato,
        );
        if (chord.isGrace) {
          final stillToCome = chords
              .skip(index)
              .where(
                (other) =>
                    other.isGrace &&
                    other.voice == chord.voice &&
                    other.staff == chord.staff &&
                    other.position == chord.position,
              )
              .length;
          start = max(0, start - _graceSeconds * stillToCome);
          end = start + _graceSeconds;
        } else if (isStaccato) {
          end = start + (writtenEnd - start) * .5;
        } else if (_slurredOn.contains(chord)) {
          end = writtenEnd + _legatoOverlap;
        } else if (!chord.articulations.contains(Articulation.tenuto)) {
          end = max(start + (writtenEnd - start) * .9, writtenEnd - .12);
        }

        var velocity = _velocityAt(position);
        if (chord.position.isZero && !chord.isGrace) velocity += 4;
        if (_accents.contains(position)) velocity += 20;
        if (chord.articulations.contains(Articulation.strongAccent)) {
          velocity += 20;
        } else if (chord.articulations.contains(Articulation.accent)) {
          velocity += 14;
        }

        final isPizzicato =
            _pizzicato.where((c) => c.at <= position).lastOrNull?.isOn ?? false;
        final touch = isPizzicato
            ? Touch.pizzicato
            : isStaccato
            ? Touch.staccato
            : _slurredFrom.contains(chord)
            ? Touch.legato
            : Touch.sustained;
        final transposition = measure
            .contextAt(chord.position, contexts[visit.index])
            .transposeFor(chord.staff)
            .effectiveInterval
            .chromaticSemitones;

        for (final note in chord.notes) {
          final key = switch (note.pitch) {
            final pitch? => pitch.midiNumber + transposition,
            // MusicXML counts the keys of a drum kit from 1.
            null => switch ((_unpitchedKey(note), note.unpitchedPosition)) {
              (final key?, _) => key - 1,
              (null, final position?) when _isDrumKit =>
                _drumsFromD4Up[max(
                  0,
                  min(
                    position.diatonicValue - _d4.diatonicValue,
                    _drumsFromD4Up.length - 1,
                  ),
                )],
              _ => null,
            },
          };
          if (key == null || key < 0 || key > 127) continue;

          final goesOn =
              note.tie == TieState.start || note.tie == TieState.stopStart;
          final isGoingOn =
              note.tie == TieState.stop || note.tie == TieState.stopStart;
          final slot = (chord.staff, chord.voice, key);
          final before = isGoingOn ? _takeTied(tied, slot, start) : null;
          if (before != null) {
            before.end = goesOn ? writtenEnd : end;
            if (goesOn) tied[slot] = before;
            continue;
          }
          final timed = TimedNote(
            key: key,
            start: start,
            end: goesOn ? writtenEnd : end,
            velocity: velocity.round().clamp(1, 127),
            touch: touch,
            instrumentId: note.instrumentId,
          );
          notes.add(timed);
          if (goesOn) tied[slot] = timed;
        }
      }
    }

    _holdUnderPedal(notes, pedal, measures.isEmpty ? 0 : measures.last.end);
    notes.sort((a, b) => a.start.compareTo(b.start));
    _strikeEachKeyOnceAtATime(notes);
    return TimedPart(notes: notes, loudness: loudness);
  }

  /// The note that [slot] goes on from at [start], which some files have in
  /// another voice.
  static TimedNote? _takeTied(
    Map<(int staff, int voice, int key), TimedNote> tied,
    (int staff, int voice, int key) slot,
    double start,
  ) {
    bool reaches((int, int, int) other) =>
        other.$1 == slot.$1 &&
        other.$3 == slot.$3 &&
        ((tied[other]?.end ?? -1) - start).abs() < .001;
    final from = reaches(slot) ? slot : tied.keys.where(reaches).firstOrNull;
    return from == null ? null : tied.remove(from);
  }

  int? _unpitchedKey(Note note) {
    final instruments = part.midiInstruments;
    return (instruments
                .where((instrument) => instrument.id == note.instrumentId)
                .firstOrNull ??
            instruments.firstOrNull)
        ?.unpitched;
  }

  static void _holdUnderPedal(
    List<TimedNote> notes,
    List<({double at, bool isDown})> pedal,
    double end,
  ) {
    if (pedal.isEmpty) return;
    for (final note in notes) {
      // A slurred note that only runs into the next pedal is not held by it.
      final letGo = max(note.start, note.end - _legatoOverlap - .001);
      final last = pedal.where((change) => change.at <= letGo).lastOrNull;
      if (last == null || !last.isDown) continue;
      final up = pedal
          .where((change) => change.at > letGo && !change.isDown)
          .firstOrNull;
      note.end = max(note.end, up?.at ?? end);
    }
  }

  /// A key has to come up before it can go down again, and two voices that
  /// strike the same one together sound as one note. One that is struck again
  /// while another voice holds it is held for as long.
  static void _strikeEachKeyOnceAtATime(List<TimedNote> notes) {
    final last = <(String?, int), TimedNote>{};
    notes.removeWhere((note) {
      final slot = (note.instrumentId, note.key);
      final before = last[slot];
      if (before != null && note.start - before.start < .001) {
        before.end = max(before.end, note.end);
        return true;
      }
      if (before != null && before.end > note.start) {
        note.end = max(note.end, before.end);
        before.end = note.start;
      }
      last[slot] = note;
      return false;
    });
  }
}
