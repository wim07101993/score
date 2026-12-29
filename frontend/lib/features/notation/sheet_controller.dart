import 'package:songbird_music_notation/songbird_music_notation.dart';

/// The engraver's controller of a score, which gives the width of a phone
/// held upright to the music: without the margin of a printed page, and without the
/// names of the parts.
///
/// The engraver indents every line of music by the widest name there is, not
/// only the first line, where the names are written in full. On a phone the
/// names and the margin are a good part of the width, lost on every line.
class SheetController({
  required super.score,
  super.minZoom,
  super.maxZoom,
}) extends ScoreController {
  bool _isLayingOut = false;
  bool _isNarrow = false;

  /// Whether the music gets the width of the margin and the names.
  ///
  /// Nobody is told of a change, as the sheet sets this while it is built. The
  /// layout it asks for next follows it.
  bool get isNarrow => _isNarrow;

  set isNarrow(bool value) {
    if (_isNarrow == value) {
      return;
    }
    _isNarrow = value;
    invalidateLayout();
  }

  @override
  ScoreLayout layoutFor(double pixelWidth) {
    // Set here and not by the sheet, so that the margin and the names change
    // in the same layout: one with only one of them changed is of another
    // height, and the scroll would be held to that.
    _isLayingOut = true;
    try {
      style = style.copyWith(
        pageMargin: isNarrow ? 0 : const EngravingStyle().pageMargin,
      );
      // With empty parts left out, the staves are of other parts from line to
      // line, and only the names tell which. A part on its own is on all of
      // them.
      return isNarrow && (!style.hideEmptyParts || visibleParts.length < 2)
          ? _layoutWithoutPartNames(pixelWidth)
          : super.layoutFor(pixelWidth);
    } finally {
      _isLayingOut = false;
    }
  }

  /// Laying out is done while building, when nobody may be told to build
  /// again. Nor is there anything to tell: whoever asked gets the new layout.
  @override
  void notifyListeners() {
    if (!_isLayingOut) {
      super.notifyListeners();
    }
  }

  ScoreLayout _layoutWithoutPartNames(double pixelWidth) {
    // The engraver has no setting for this. Making the names tiny would make
    // the measure numbers tiny too, as those are sized by them. Whether a name
    // is printed is part of the score, which can be downloaded as it is on
    // screen, so it is put back as soon as the lines are laid out.
    final printed = [
      for (final part in score.parts)
        (part, name: part.printName, abbreviation: part.printAbbreviation),
    ];
    try {
      for (final part in score.parts) {
        part
          ..printName = false
          ..printAbbreviation = false;
      }
      return super.layoutFor(pixelWidth);
    } finally {
      for (final (part, :name, :abbreviation) in printed) {
        part
          ..printName = name
          ..printAbbreviation = abbreviation;
      }
    }
  }
}
