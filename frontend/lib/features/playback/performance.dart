import 'dart:math';
import 'dart:typed_data';

import 'package:dart_melty_soundfont/synthesizer.dart';
import 'package:dart_melty_soundfont/synthesizer_settings.dart';
import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/performed_line.dart';
import 'package:score/features/playback/playable_instrument.dart';
import 'package:score/features/playback/timed_score.dart';

/// Makes the sound of a score, a piece at a time and from start to end.
class Performance({
  required final List<PerformedLine> lines,

  /// How long the music itself takes.
  required final double musicSeconds,
  var Set<int> _silentParts = const {},
  var int _transposition = 0,
}) {
  static const sampleRate = 44100;

  /// How long the last notes get to fade.
  static const _fadeSeconds = 2.5;

  final _sections = <InstrumentSound, List<_Section>>{};
  int _frame = 0;

  double get seconds => musicSeconds + _fadeSeconds;

  bool get isFinished => _frame >= seconds * sampleRate;

  Set<InstrumentSound> get instruments => _sections.keys.toSet();

  /// Lets nothing be heard of [parts], and everything of the others.
  void silence(Set<int> parts) {
    _silentParts = parts;
    for (final section in _sections.values.expand((sections) => sections)) {
      section.silence(parts, _frame);
    }
  }

  /// Has everything but the drums sound [semitones] higher than the notes say.
  void transpose(int semitones) {
    _transposition = semitones;
    for (final section in _sections.values.expand((sections) => sections)) {
      section.transpose(semitones, _frame);
    }
  }

  /// Has [instrument] play the lines that are for [sound] from here on. They
  /// are not heard before.
  void bringIn(InstrumentSound sound, PlayableInstrument instrument) {
    final lines = [
      for (final line in this.lines)
        if (line.sound == sound) ..._splitIntoIndependentSwells(line),
    ];
    _sections[sound] = [
      for (var i = 0; i < lines.length; i += _Section.maxLines)
        _Section(
          sound: sound,
          instrument: instrument,
          lines: lines.skip(i).take(_Section.maxLines).toList(),
          silentParts: _silentParts,
          transposition: _transposition,
          frame: _frame,
        ),
    ];
  }

  /// The next [frames] of sound: left and right in turn.
  Int16List render(int frames) {
    final mix = Float32List(frames * 2);
    for (final section in _sections.values.expand((sections) => sections)) {
      section.addTo(mix, _frame);
    }
    _frame += frames;
    final sound = Int16List(frames * 2);
    for (var i = 0; i < mix.length; i++) {
      final level = mix[i].abs();
      // Leaves quiet sound alone and bends the loudest peaks under full scale.
      final bent = level < .7
          ? level
          : .7 + .29 * (1 - exp(-(level - .7) / .29));
      sound[i] = ((mix[i] < 0 ? -bent : bent) * 32767).round();
    }
    return sound;
  }
}

/// Everybody who plays the same instrument, each on a channel of their own.
class _Section({
  required final InstrumentSound sound,
  required PlayableInstrument instrument,
  required final List<PerformedLine> lines,
  required var Set<int> silentParts,
  required var int transposition,
  required int frame,
}) {
  this {
    _synthesizer.masterVolume = _loudness * instrument.gain;
    for (final (index, line) in lines.indexed) {
      _control(index, _channelVolume, 127);
      _control(index, _expression, _normalExpression);
      _plan(index, line);
    }
    _events.sort(
      (a, b) => a.frame != b.frame ? a.frame - b.frame : a.order - b.order,
    );
    _next = _firstEventFrom(frame);
    _goOnWithHeldNotes(frame, lines.indexed.map((entry) => entry.$1));
  }

  /// A synthesizer has 16 channels, and keeps one of them for percussion.
  static const maxLines = 15;

  static const _bank = 0x00;
  static const _channelVolume = 0x07;
  static const _expression = 0x0B;

  /// Leaves room above it, for a note that becomes louder while it sounds.
  static const _normalExpression = 100;

  /// How loud everything is together. The square makes up for
  /// [_normalExpression], as that is how a synthesizer reads it.
  static const _loudness =
      1.9 * (127 / _normalExpression) * (127 / _normalExpression);

  /// How often a note follows a swell.
  static const _swellSeconds = .03;

  /// How long the room goes on sounding after the last note.
  static const _echoFrames = 3 * Performance.sampleRate;

  final Synthesizer _synthesizer = Synthesizer.load(
    instrument.font,
    // ignore: avoid_redundant_argument_values, it has to be this one.
    SynthesizerSettings(sampleRate: Performance.sampleRate),
  );
  final _events = <({int frame, int order, void Function() act})>[];
  int _next = 0;
  int _framesWithoutNotes = _echoFrames;

  static int _channelOf(int line) =>
      line < Synthesizer.percussionChannel ? line : line + 1;

  void _control(int line, int number, int value) =>
      _synthesizer.processMidiMessage(
        channel: _channelOf(line),
        command: 0xB0,
        data1: number,
        data2: value,
      );

  int _keyOf(TimedNote note) =>
      sound == InstrumentSound.drumKit ? note.key : note.key + transposition;

  void _strike(int line, TimedNote note) {
    final key = _keyOf(note);
    if (silentParts.contains(lines[line].part) || key < 0 || key > 127) return;
    // The recordings of each touch are in a bank of their own. An instrument
    // that has only one bank plays everything with that.
    _control(line, _bank, note.touch.index);
    _control(line, _expression, _normalExpression);
    _synthesizer.noteOn(
      channel: _channelOf(line),
      key: key,
      velocity: note.velocity,
    );
  }

  void _plan(int index, PerformedLine line) {
    void at(double seconds, int order, void Function() act) => _events.add((
      frame: (seconds * Performance.sampleRate).round(),
      order: order,
      act: act,
    ));
    for (final note in line.notes) {
      at(note.start, 1, () => _strike(index, note));
      at(
        note.end,
        0,
        () => _synthesizer.noteOff(
          channel: _channelOf(index),
          key: _keyOf(note),
        ),
      );
      if (!sound.isSustained ||
          note.touch == Touch.staccato ||
          note.touch == Touch.pizzicato) {
        continue;
      }
      final struck = line.loudness.velocityAt(note.start);
      for (
        var seconds = note.start + _swellSeconds;
        seconds < note.end;
        seconds += _swellSeconds
      ) {
        final now = line.loudness.velocityAt(seconds);
        if ((now - struck).abs() < .5) continue;
        final value = (_normalExpression * now / struck).round().clamp(20, 127);
        at(seconds, 2, () => _control(index, _expression, value));
      }
    }
  }

  int _firstEventFrom(int frame) {
    final next = _events.indexWhere((event) => event.frame >= frame);
    return next < 0 ? _events.length : next;
  }

  /// Strikes the notes again that are halfway at [frame], so that a player who
  /// comes in then is heard right away. What only fades is left until its next
  /// note.
  void _goOnWithHeldNotes(int frame, Iterable<int> players) {
    if (!sound.isSustained) return;
    final seconds = frame / Performance.sampleRate;
    for (final line in players) {
      for (final note in lines[line].notes) {
        if (note.start >= seconds) break;
        if (note.end > seconds) _strike(line, note);
      }
    }
  }

  void silence(Set<int> parts, int frame) {
    final before = silentParts;
    silentParts = parts;
    final backIn = <int>[];
    for (final (index, line) in lines.indexed) {
      final wasSilent = before.contains(line.part);
      final isSilent = parts.contains(line.part);
      if (isSilent && !wasSilent) {
        _synthesizer.noteOffAll(channel: _channelOf(index));
      } else if (wasSilent && !isSilent) {
        backIn.add(index);
      }
    }
    _goOnWithHeldNotes(frame, backIn);
  }

  void transpose(int semitones, int frame) {
    if (semitones == transposition || sound == InstrumentSound.drumKit) return;
    transposition = semitones;
    _synthesizer.noteOffAll();
    _goOnWithHeldNotes(frame, lines.indexed.map((entry) => entry.$1));
  }

  void addTo(Float32List mix, int startFrame) {
    final frames = mix.length ~/ 2;
    var done = 0;
    while (done < frames) {
      while (_next < _events.length &&
          _events[_next].frame <= startFrame + done) {
        _events[_next++].act();
      }
      final until = _next < _events.length
          ? min(frames, _events[_next].frame - startFrame)
          : frames;
      final length = until - done;
      _framesWithoutNotes = _synthesizer.activeVoiceCount() > 0
          ? 0
          : _framesWithoutNotes + length;
      // Who has nothing to play for a while costs nothing.
      if (_framesWithoutNotes < _echoFrames) {
        final left = Float32List(length);
        final right = Float32List(length);
        _synthesizer.render(left, right);
        for (var i = 0; i < length; i++) {
          mix[(done + i) * 2] += left[i];
          mix[(done + i) * 2 + 1] += right[i];
        }
      }
      done = until;
    }
  }
}

/// A channel swells as one, so notes of [line] that sound together without
/// having started together each need a channel of their own.
List<PerformedLine> _splitIntoIndependentSwells(PerformedLine line) {
  if (!line.sound.isSustained) return [line];
  final channels = <({List<TimedNote> notes, double end})>[];
  for (final note in line.notes) {
    final free = channels.indexWhere(
      (channel) =>
          channel.end <= note.start || channel.notes.last.start == note.start,
    );
    if (free < 0) {
      channels.add((notes: [note], end: note.end));
      continue;
    }
    final (:notes, :end) = channels[free];
    channels[free] = (notes: notes..add(note), end: max(end, note.end));
  }
  return [
    for (final (:notes, end: _) in channels)
      PerformedLine(
        part: line.part,
        sound: line.sound,
        notes: notes,
        loudness: line.loudness,
      ),
  ];
}

extension on List<LoudnessPoint> {
  double velocityAt(double seconds) {
    var from = 0;
    var to = length;
    while (from < to) {
      final middle = (from + to) >> 1;
      if (this[middle].seconds <= seconds) {
        from = middle + 1;
      } else {
        to = middle;
      }
    }
    if (from == 0) return first.velocity;
    final before = this[from - 1];
    if (from == length) return before.velocity;
    final after = this[from];
    final part = (seconds - before.seconds) / (after.seconds - before.seconds);
    return before.velocity + (after.velocity - before.velocity) * part;
  }
}
