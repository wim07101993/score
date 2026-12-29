import 'package:material_ui/material_ui.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

enum MeasureNumbers({
  required final MeasureNumbering numbering,
}) {
  never(numbering: MeasureNumbering.none),
  everyLine(numbering: MeasureNumbering.everySystem),
  everyFifthMeasure(numbering: MeasureNumbering.every(5)),
  everyMeasure(numbering: MeasureNumbering.every(1)),
}

/// How the reader wants the music arranged on the page, whichever score it is.
///
/// The spaces and sizes are shares of what the engraver gives them by itself:
/// 1 is its own choice, 2 twice as much.
@immutable
class const SheetLayout({
  final double noteSpacing = 1,
  final double staffSpacing = 1,
  final double lineSpacing = 1,
  final double lyricSize = 1,
  final double chordSize = 1,

  /// The most measures there are on a line, or null for as many as fit.
  final int? measuresPerLine,

  /// Whether a line ends where the printed page the score comes from ended it.
  /// With [measuresPerLine] set they are not followed: taken together, the two
  /// would leave lines of a single measure.
  final bool followsPrintedLines = true,
  final MeasureNumbers measureNumbers = MeasureNumbers.everyLine,
}) {
  static const double smallest = 0.6;
  static const double largest = 2;
  static const int mostMeasuresPerLine = 8;

  EngravingStyle applyTo(EngravingStyle style) {
    const own = EngravingStyle();
    return style.copyWith(
      spacingWidth: own.spacingWidth * noteSpacing,
      minimumNoteSpacing: own.minimumNoteSpacing * noteSpacing,
      staffDistance: own.staffDistance * staffSpacing,
      partDistance: own.partDistance * staffSpacing,
      systemDistance: own.systemDistance * lineSpacing,
      lyricFontSize: own.lyricFontSize * lyricSize,
      // The verses are under each other, and larger ones need more room.
      lyricLineHeight: own.lyricLineHeight * lyricSize,
      chordFontSize: own.chordFontSize * chordSize,
      measuresPerSystem: measuresPerLine,
      honourSystemBreaks: followsPrintedLines && measuresPerLine == null,
      measureNumbers: measureNumbers.numbering,
    );
  }

  SheetLayout copyWith({
    double? noteSpacing,
    double? staffSpacing,
    double? lineSpacing,
    double? lyricSize,
    double? chordSize,
    int? Function()? measuresPerLine,
    bool? followsPrintedLines,
    MeasureNumbers? measureNumbers,
  }) => SheetLayout(
    noteSpacing: noteSpacing ?? this.noteSpacing,
    staffSpacing: staffSpacing ?? this.staffSpacing,
    lineSpacing: lineSpacing ?? this.lineSpacing,
    lyricSize: lyricSize ?? this.lyricSize,
    chordSize: chordSize ?? this.chordSize,
    measuresPerLine: measuresPerLine == null
        ? this.measuresPerLine
        : measuresPerLine(),
    followsPrintedLines: followsPrintedLines ?? this.followsPrintedLines,
    measureNumbers: measureNumbers ?? this.measureNumbers,
  );

  @override
  bool operator ==(Object other) =>
      other is SheetLayout &&
      other.noteSpacing == noteSpacing &&
      other.staffSpacing == staffSpacing &&
      other.lineSpacing == lineSpacing &&
      other.lyricSize == lyricSize &&
      other.chordSize == chordSize &&
      other.measuresPerLine == measuresPerLine &&
      other.followsPrintedLines == followsPrintedLines &&
      other.measureNumbers == measureNumbers;

  @override
  int get hashCode => Object.hash(
    noteSpacing,
    staffSpacing,
    lineSpacing,
    lyricSize,
    chordSize,
    measuresPerLine,
    followsPrintedLines,
    measureNumbers,
  );
}
