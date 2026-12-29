import 'dart:ui';

import 'package:score/features/notation/annotations/stroke.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';
import 'package:songbird_score/songbird_score.dart';

/// Where strokes are on a page of laid out music, in staff spaces.
extension StrokePlacement on ScoreLayout {
  /// The points of [stroke] on this page, or null where the staff or the
  /// measure it is held to is not on it: the part is hidden, or the score was
  /// replaced by a shorter one.
  List<Offset>? pagePointsOf(Stroke stroke) {
    for (final system in systems) {
      for (final slot in system.measures) {
        if (slot.index != stroke.measure) {
          continue;
        }
        for (final staff in system.staves) {
          if (staff.part.id == stroke.partId &&
              staff.staffNumber == stroke.staff) {
            final origin = Offset(
              system.left + slot.xFor(stroke.position),
              staff.pageTop,
            );
            return [for (final point in stroke.points) origin + point];
          }
        }
        return null;
      }
    }
    return null;
  }

  /// The stroke through [points] on this page, held to the note that is
  /// nearest to the middle of it, on the staff that is nearest.
  ///
  /// It is held to the same note as [companion] when there is one, so that the
  /// letters of a word keep their distance when the notes under them do not.
  ///
  /// Null when there is no music to hold it to.
  Stroke? strokeThrough(
    List<Offset> points, {
    Stroke? companion,
    Color? color,
  }) {
    if (companion != null) {
      final from = pagePointsOf(companion);
      if (from != null) {
        return _strokeFrom(
          from.first - companion.points.first,
          points,
          partId: companion.partId,
          staff: companion.staff,
          measure: companion.measure,
          position: companion.position,
          color: color,
        );
      }
    }

    final middle = boundsOfPoints(points).center;
    SystemLayout? system;
    StaffLayout? staff;
    var nearest = double.infinity;
    for (final candidateSystem in systems) {
      for (final candidate in candidateSystem.staves) {
        final distance =
            (middle.dy -
                    middle.dy.clamp(candidate.pageTop, candidate.pageBottom))
                .abs();
        if (distance < nearest) {
          nearest = distance;
          system = candidateSystem;
          staff = candidate;
        }
      }
    }
    if (system == null || staff == null) {
      return null;
    }
    final slot = system.measureAtX(middle.dx) ?? system.measures.firstOrNull;
    if (slot == null) {
      return null;
    }

    final x = middle.dx - system.left;
    var position = Fraction.zero;
    var distance = double.infinity;
    for (final MapEntry(:key, :value) in slot.columnPositions.entries) {
      if (!key.isNegative && (value - x).abs() < distance) {
        distance = (value - x).abs();
        position = key;
      }
    }
    return _strokeFrom(
      Offset(system.left + slot.xFor(position), staff.pageTop),
      points,
      partId: staff.part.id,
      staff: staff.staffNumber,
      measure: slot.index,
      position: position,
      color: color,
    );
  }

  static Stroke _strokeFrom(
    Offset origin,
    List<Offset> points, {
    required String partId,
    required int staff,
    required int measure,
    required Fraction position,
    required Color? color,
  }) {
    // A hundredth of a staff space is less than a pixel at any zoom, and says
    // it in far fewer digits.
    double rounded(double value) => (value * 100).round() / 100;
    return Stroke(
      partId: partId,
      staff: staff,
      measure: measure,
      position: position,
      color: color,
      points: [
        for (final point in points)
          Offset(rounded(point.dx - origin.dx), rounded(point.dy - origin.dy)),
      ],
    );
  }
}

Rect boundsOfPoints(List<Offset> points) {
  var bounds = Rect.fromPoints(points.first, points.first);
  for (final point in points) {
    bounds = bounds.expandToInclude(Rect.fromPoints(point, point));
  }
  return bounds;
}

/// How far [point] is from the line through [line].
double distanceToLine(Offset point, List<Offset> line) {
  var nearest = (point - line.first).distance;
  for (var i = 1; i < line.length; i++) {
    final distance = _distanceToSegment(point, line[i - 1], line[i]);
    if (distance < nearest) {
      nearest = distance;
    }
  }
  return nearest;
}

/// [points] without those that a line through the others passes within
/// [tolerance] of. A tablet reports the pencil a hundred times a second or
/// more, and most of that says nothing about the shape.
List<Offset> simplifiedLine(List<Offset> points, {required double tolerance}) {
  if (points.length < 3) {
    return points;
  }
  final isKept = List.filled(points.length, false);
  isKept.first = isKept.last = true;
  final open = [(0, points.length - 1)];
  while (open.isNotEmpty) {
    final (first, last) = open.removeLast();
    var furthest = first;
    var distance = tolerance;
    for (var i = first + 1; i < last; i++) {
      final off = _distanceToSegment(points[i], points[first], points[last]);
      if (off > distance) {
        distance = off;
        furthest = i;
      }
    }
    if (furthest != first) {
      isKept[furthest] = true;
      open
        ..add((first, furthest))
        ..add((furthest, last));
    }
  }
  return [
    for (final (i, point) in points.indexed)
      if (isKept[i]) point,
  ];
}

double _distanceToSegment(Offset point, Offset from, Offset to) {
  final along = to - from;
  final length = along.distanceSquared;
  if (length == 0) {
    return (point - from).distance;
  }
  final toPoint = point - from;
  final share = ((toPoint.dx * along.dx + toPoint.dy * along.dy) / length)
      .clamp(0.0, 1.0);
  return (toPoint - along * share).distance;
}
