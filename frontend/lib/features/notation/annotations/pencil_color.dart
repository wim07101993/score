import 'dart:ui';

/// The pencils there are to draw on a score with.
enum PencilColor(
  final String label,

  /// Null for the plain pencil, which is as dark as the page it is on asks for.
  final Color? color,
) {
  plain('Pencil', null),
  red('Red', Color(0xFFD32F2F)),
  orange('Orange', Color(0xFFE07000)),
  green('Green', Color(0xFF2E7D32)),
  blue('Blue', Color(0xFF1565C0)),
  purple('Purple', Color(0xFF8E24AA)),
}
