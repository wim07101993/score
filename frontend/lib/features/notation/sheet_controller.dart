import 'dart:math' as math;

import 'package:songbird_music_notation/songbird_music_notation.dart';
import 'package:songbird_score/songbird_score.dart';

/// The engraver's controller of a score, which keeps the music on the screen
/// it is read from.
///
/// - In a narrow window the width goes to the music: without the margin of a
///   printed page, without the names of the parts, and without the line breaks
///   of the printed page. The engraver indents every line of music by the
///   widest name there is, not only the first line, where the names are
///   written in full.
/// - Music that would run off the side of the screen is drawn smaller than the
///   zoom that was asked for.
/// - A title that is wider than the screen is written smaller.
class SheetController({
  required super.score,
  super.minZoom,
  super.maxZoom,
}) extends ScoreController {
  /// The narrowest window, in logical pixels, whose sheets are laid out like a
  /// page while the music is at its natural size. The window and not the sheet:
  /// beside the side panel of a wide window a sheet can be narrow as well, but
  /// there the panel can be closed.
  static const double minPageWindowWidth = 600;

  /// The width of the window the sheet is in, in logical pixels.
  ///
  /// Nobody is told of a change, as the sheet sets this while it is built. The
  /// layout it asks for next follows it.
  double windowWidth = double.infinity;

  bool _isLayingOut = false;
  bool _isNarrow = false;
  ({double pixelWidth, double zoom, ScoreLayout layout})? _fitted;

  /// The zoom the reader asked for, which is the one to keep: on another
  /// screen, or with this one turned, there can be room for it.
  double get chosenZoom => super.zoom;

  /// The zoom the music is drawn at: [chosenZoom], or less where the music
  /// would not fit on the screen. A pinch and the zoom buttons go on from here,
  /// so that zooming out is seen right away.
  @override
  double get zoom => staffSpace / ScoreController.defaultBaseStaffSpace;

  @override
  void zoomIn() {
    // Held back already, a larger zoom changes nothing on this screen.
    if (baseStaffSpace == ScoreController.defaultBaseStaffSpace) {
      zoom = zoom * 1.2;
    }
  }

  @override
  void zoomOut() => zoom = zoom / 1.2;

  @override
  void invalidateLayout() {
    _fitted = null;
    super.invalidateLayout();
  }

  @override
  ScoreLayout layoutFor(double pixelWidth) {
    // Everything about the layout is set here and not by the sheet, so that it
    // changes at once: a layout with only a part of it changed is of another
    // height, and the scroll would be held to that.
    _isLayingOut = true;
    try {
      // The margin and the names grow with the music, and take as much of a
      // zoomed-in tablet as they do of a phone.
      final isNarrow =
          windowWidth < minPageWindowWidth * math.max(1, chosenZoom);
      if (isNarrow != _isNarrow) {
        _isNarrow = isNarrow;
        invalidateLayout();
      }
      final fitted = _fitted;
      if (fitted != null &&
          fitted.pixelWidth == pixelWidth &&
          fitted.zoom == chosenZoom) {
        return fitted.layout;
      }
      style = style.copyWith(
        pageMargin: isNarrow ? 0 : const EngravingStyle().pageMargin,
      );
      final layout = _withTemporaryScoreChanges(() => _layOutToFit(pixelWidth));
      _fitted = (pixelWidth: pixelWidth, zoom: chosenZoom, layout: layout);
      return layout;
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

  ScoreLayout _layOutToFit(double pixelWidth) {
    // The engraver lays out no page narrower than this, but lets it run off
    // the screen.
    const minPageWidth = 16;
    baseStaffSpace = math.min(
      ScoreController.defaultBaseStaffSpace,
      pixelWidth / minPageWidth / chosenZoom,
    );
    var layout = super.layoutFor(pixelWidth);
    // Nor does it make a measure narrower than its notes ask for: one that is
    // wider than the page runs off it. The page is made as wide as the widest
    // of them, which is smaller music. That can bring another measure to the
    // start of a line, where its clef and key make it wider still.
    while (true) {
      final widest = layout.systems.fold(
        0.0,
        (widest, system) => math.max(widest, system.left + system.width),
      );
      final needed = widest + style.pageMargin;
      if (needed <= pixelWidth / staffSpace + 0.01) {
        break;
      }
      baseStaffSpace = pixelWidth / needed / chosenZoom;
      layout = super.layoutFor(pixelWidth);
    }

    final titleFontSize = _titleFontSizeOn(pixelWidth / staffSpace);
    if (titleFontSize == style.titleFontSize) {
      return layout;
    }
    style = style.copyWith(titleFontSize: titleFontSize);
    return super.layoutFor(pixelWidth);
  }

  /// In steps, as another size has the whole score measured again: a window
  /// that is made narrower should not do that on every frame.
  double _titleFontSizeOn(double pageWidth) {
    const step = 0.25;
    final largest = const EngravingStyle().titleFontSize;
    final title = score.metadata.title;
    if (title == null || title.isEmpty) {
      return largest;
    }
    final width = NotationMetrics(
      font: font,
      fonts: style.fonts,
    ).measureText(title, fontSize: 1, bold: true).width;
    final fitting = (pageWidth - 2 * style.pageMargin) / width;
    return ((fitting / step).floor() * step).clamp(step, largest);
  }

  /// The engraver has no settings for these, so they are changed in the score
  /// itself. That is also what is written out when the score is downloaded, so
  /// all of it is put back as soon as [layOut] is done.
  ScoreLayout _withTemporaryScoreChanges(ScoreLayout Function() layOut) {
    // With empty parts left out, the staves are of other parts from line to
    // line, and only the names tell which. A part on its own is on all of
    // them.
    final needsNames = style.hideEmptyParts && visibleParts.length > 1;
    final names = [
      for (final part in score.parts)
        (
          part,
          printName: part.printName,
          printAbbreviation: part.printAbbreviation,
          abbreviation: part.abbreviation,
        ),
    ];
    final breaks = <(Measure, PrintHint)>[
      // The engraver's controller follows the printed lines whatever
      // [style] says, as long as every part is shown.
      if (_isNarrow || !style.honourSystemBreaks)
        for (final part in score.parts)
          for (final measure in part.measures)
            if (measure.printHint case final hint?) (measure, hint),
    ];
    try {
      for (final part in score.parts) {
        if (needsNames) {
          // Only the first line has the full names. Without an abbreviation
          // the lines after it would not say whose they are.
          if (part.printName && (part.abbreviation ?? '').isEmpty) {
            part.abbreviation = part.name;
          }
        } else if (_isNarrow) {
          // Making the names tiny would make the measure numbers tiny too, as
          // those are sized by them.
          part
            ..printName = false
            ..printAbbreviation = false;
        }
      }
      for (final (measure, _) in breaks) {
        measure.printHint = null;
      }
      return layOut();
    } finally {
      for (final (part, :printName, :printAbbreviation, :abbreviation)
          in names) {
        part
          ..printName = printName
          ..printAbbreviation = printAbbreviation
          ..abbreviation = abbreviation;
      }
      for (final (measure, hint) in breaks) {
        measure.printHint = hint;
      }
    }
  }
}
