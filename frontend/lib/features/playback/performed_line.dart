import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/timed_score.dart';
import 'package:songbird_score/songbird_score.dart';

/// What one instrument plays in a part. Most parts have one; one that changes
/// instruments has a line for each of them.
class const PerformedLine({
  /// Which part of the score it is from.
  required final int part,
  required final InstrumentSound sound,
  required final List<TimedNote> notes,
  required final List<LoudnessPoint> loudness,
});

List<PerformedLine> performedLines(Score score, TimedScore timed) => [
  for (final (index, part) in timed.parts.indexed)
    ..._linesOfPart(index, score.parts[index], part),
];

Iterable<PerformedLine> _linesOfPart(int index, Part part, TimedPart timed) {
  final sounds = <String?, InstrumentSound>{};
  final notes = <InstrumentSound, List<TimedNote>>{};
  for (final note in timed.notes) {
    final id = note.instrumentId;
    final sound = sounds[id] ??= instrumentSoundOf(part, instrumentId: id);
    (notes[sound] ??= []).add(note);
  }
  return [
    for (final MapEntry(key: sound, value: notes) in notes.entries)
      PerformedLine(
        part: index,
        sound: sound,
        notes: notes,
        loudness: timed.loudness,
      ),
  ];
}
