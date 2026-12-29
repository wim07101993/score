import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:score/helpers/json_map_extensions.dart';
import 'package:songbird_score/songbird_score.dart';

/// One line of the pencil on a score, from where it was put down to where it
/// was lifted.
///
/// Music is laid out anew for every screen, zoom and choice of parts, so a
/// stroke has no place on a page. It is held to a place in the music: a moment
/// in a measure, on a staff. Its [points] are measured from there, in staff
/// spaces, so that it moves and grows with the notes it was drawn on.
@immutable
class const Stroke({
  required final String partId,

  /// Which staff of the part, counting from one.
  required final int staff,

  /// Which measure of the score, counting from zero.
  required final int measure,

  /// The moment in the measure, in whole notes.
  required final Fraction position,

  /// The colour of the pencil on white paper, or null for the plain pencil.
  final Color? color,

  /// How far right of the moment and below the top line of the staff the
  /// pencil went, in staff spaces.
  required final List<Offset> points,
}) {
  factory fromJson(Map json) => Stroke(
    partId: json.get<String>('part_id') ?? '',
    staff: json.get('staff', parser: int.tryParse) ?? 1,
    measure: json.get('measure', parser: int.tryParse) ?? 0,
    position: Fraction.parse(json.get<String>('position') ?? '0/1'),
    color: json.get<Color>('color', parser: colorFromHex),
    points: json
        .getList<List>('points')
        .map(
          (point) => Offset(
            (point[0] as num).toDouble(),
            (point[1] as num).toDouble(),
          ),
        )
        .toList(growable: false),
  );

  Map<String, Object?> toJson() => {
    'part_id': partId,
    'staff': staff,
    'measure': measure,
    'position': '${position.numerator}/${position.denominator}',
    if (color case final color?) 'color': colorToHex(color),
    'points': [
      for (final point in points) [point.dx, point.dy],
    ],
  };

  @override
  bool operator ==(Object other) =>
      other is Stroke &&
      other.partId == partId &&
      other.staff == staff &&
      other.measure == measure &&
      other.position == position &&
      other.color == color &&
      listEquals(other.points, points);

  @override
  int get hashCode => Object.hash(
    partId,
    staff,
    measure,
    position,
    color,
    Object.hashAll(points),
  );
}

/// `#d32f2f` as a colour, or null when [hex] is nothing like it.
Color? colorFromHex(String hex) {
  final digits = RegExp(r'^#([0-9a-f]{6})$').firstMatch(hex)?.group(1);
  return digits == null
      ? null
      : Color(0xFF000000 | int.parse(digits, radix: 16));
}

String colorToHex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
