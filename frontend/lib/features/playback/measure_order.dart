import 'package:songbird_score/songbird_score.dart';

/// The indices of the measures of [score] in the order they are played, with
/// the repeats, the endings and the jumps (D.C., D.S., coda, fine) followed.
///
/// After a jump the repeats are not taken again and only the last ending is
/// played, which is how a player reads them where the music does not say
/// otherwise.
List<int> measureOrder(Score score) {
  final marks = _readMarks(score);
  final order = <int>[];
  var index = 0;
  var sectionStart = 0;
  var pass = 1;
  var jumped = false;

  while (index < marks.length) {
    final mark = marks[index];
    if (mark.opensRepeat && index != sectionStart) {
      sectionStart = index;
      pass = 1;
    }

    final ending = mark.ending;
    if (ending != null &&
        (jumped ? !ending.isLast : !ending.numbers.contains(pass)) &&
        !(ending.isLast && pass > ending.numbers.last)) {
      index++;
      if (mark.closesRepeat && marks.elementAtOrNull(index)?.ending == null) {
        sectionStart = index;
        pass = 1;
      }
      continue;
    }

    order.add(index);
    if (jumped && mark.fine) break;
    if (jumped && mark.toCoda) {
      final coda = marks.indexWhere((other) => other.coda, index + 1);
      if (coda >= 0) {
        index = sectionStart = coda;
        pass = 1;
        continue;
      }
    }

    if (mark.closesRepeat && !jumped) {
      final times =
          mark.times ??
          switch (ending) {
            null => 2,
            _ when ending.isLast => ending.numbers.last,
            _ => ending.numbers.last + 1,
          };
      if (pass < times) {
        pass++;
        index = sectionStart;
        continue;
      }
    }
    final hasEndingForNow =
        marks.elementAtOrNull(index + 1)?.ending?.numbers.contains(pass) ??
        false;
    if ((mark.closesRepeat && !hasEndingForNow) ||
        (ending != null && ending.isLast && ending.ends)) {
      sectionStart = index + 1;
      pass = 1;
    }

    if (!jumped && (mark.daCapo || mark.dalSegno)) {
      jumped = true;
      var segno = mark.dalSegno
          ? marks.lastIndexWhere((other) => other.segno, index - 1)
          : 0;
      if (segno < 0 && mark.segno) segno = index;
      index = sectionStart = segno < 0 ? 0 : segno;
      pass = 1;
      continue;
    }
    index++;
  }
  return order;
}

class _EndingMark(final List<int> numbers) {
  /// No other ending follows this one directly, and it is not a first one:
  /// that is for before a repeat, also where the file has no second.
  bool isLast = true;

  /// The measure is the last one under the bracket.
  bool ends = false;
}

class _MeasureMarks() {
  bool opensRepeat = false;
  bool closesRepeat = false;
  int? times;
  _EndingMark? ending;
  bool segno = false;
  bool coda = false;
  bool toCoda = false;
  bool fine = false;
  bool daCapo = false;
  bool dalSegno = false;
}

final _daCapo = RegExp(r'^\s*(d\.\s*c\.|da\s+capo)', caseSensitive: false);
final _dalSegno = RegExp(r'^\s*(d\.\s*s\.|dal\s+segno)', caseSensitive: false);
final _toCoda = RegExp(r'^\s*to\s+coda', caseSensitive: false);
final _fine = RegExp(r'^\s*fine\s*$', caseSensitive: false);

/// What every measure says about the order, taken from all the parts: a file
/// is free to write a repeat or a jump in the first part only.
List<_MeasureMarks> _readMarks(Score score) {
  final marks = <_MeasureMarks>[];
  for (final part in score.parts) {
    while (marks.length < part.measures.length) {
      marks.add(_MeasureMarks());
    }

    List<int>? openEnding;
    for (final (index, measure) in part.measures.indexed) {
      final mark = marks[index];
      for (final barline in [measure.leftBarline, measure.rightBarline]) {
        if (barline == null) continue;
        mark.segno |= barline.segno;
        mark.coda |= barline.coda;
        switch (barline.repeat?.direction) {
          case RepeatDirection.forward:
            mark.opensRepeat = true;
          case RepeatDirection.backward:
            mark.closesRepeat = true;
            mark.times ??= barline.repeat?.times;
          case null:
        }
      }

      final opened = measure.leftBarline?.ending;
      if (opened != null &&
          opened.type == EndingType.start &&
          opened.numbers.isNotEmpty) {
        openEnding = [...opened.numbers]..sort();
      } else if (mark.opensRepeat) {
        openEnding = null;
      }
      final closed = measure.rightBarline?.ending;
      final ends =
          mark.closesRepeat ||
          (closed != null && closed.type != EndingType.start);
      // Some files only say where the first ending stops.
      if (closed != null && mark.closesRepeat) openEnding ??= [1];
      if (openEnding != null) {
        (mark.ending ??= _EndingMark(openEnding)).ends |= ends;
      }
      if (ends) openEnding = null;

      for (final direction in measure.directions) {
        final sound = direction.sound;
        final words = direction.types.whereType<WordsDirection>();
        // A sound on its own counts where it stands, which at the start of a
        // measure is the barline before it. Dorico writes its jumps that way.
        final isAtBarlineBefore =
            direction.types.isEmpty && direction.position.isZero && index > 0;
        final jumpedFrom = isAtBarlineBefore ? marks[index - 1] : mark;
        final daCapo =
            (sound?.dacapo ?? false) ||
            words.any((words) => _daCapo.hasMatch(words.text));
        final dalSegno =
            sound?.dalsegno != null ||
            words.any((words) => _dalSegno.hasMatch(words.text));
        final hasCoda =
            sound?.coda != null ||
            direction.types.any((type) => type is CodaDirection);
        // The sign alone, after the last note, is where the jump is from.
        final isAfterLastNote =
            !direction.position.isZero &&
            direction.position >= measure.writtenDuration;
        final toCoda =
            sound?.tocoda != null ||
            words.any((words) => _toCoda.hasMatch(words.text)) ||
            (hasCoda && isAfterLastNote);
        jumpedFrom
          ..daCapo |= daCapo
          ..dalSegno |= dalSegno
          ..toCoda |= toCoda
          ..fine |=
              sound?.fine != null ||
              words.any((words) => _fine.hasMatch(words.text));
        // The words of a jump often have the sign it goes to next to them.
        final isJump = daCapo || dalSegno || toCoda;
        mark
          ..segno |=
              sound?.segno != null ||
              (!isJump && direction.types.any((type) => type is SegnoDirection))
          ..coda |= hasCoda && !isJump;
      }
    }
  }

  _extendFirstEndingsToRepeat(marks);
  for (var index = marks.length - 1; index >= 0; index--) {
    final ending = marks[index].ending;
    if (ending == null) continue;
    final next = marks.elementAtOrNull(index + 1)?.ending;
    ending.isLast = next == null
        ? !ending.numbers.contains(1)
        : !ending.ends && next.isLast;
  }
  return marks;
}

/// A first ending goes on up to its repeat sign, also where its bracket stops
/// before that.
void _extendFirstEndingsToRepeat(List<_MeasureMarks> marks) {
  for (final (index, mark) in marks.indexed) {
    final ending = mark.ending;
    if (ending == null ||
        !ending.ends ||
        !ending.numbers.contains(1) ||
        mark.closesRepeat) {
      continue;
    }
    final closing = marks.indexWhere(
      (other) =>
          other.closesRepeat || other.opensRepeat || other.ending != null,
      index + 1,
    );
    if (closing < 0 ||
        !marks[closing].closesRepeat ||
        marks[closing].opensRepeat ||
        marks[closing].ending != null) {
      continue;
    }
    ending.ends = false;
    for (var under = index + 1; under <= closing; under++) {
      marks[under].ending = _EndingMark(ending.numbers)
        ..ends = under == closing;
    }
  }
}
