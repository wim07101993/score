import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/sheet_palette.dart';
import 'package:score/features/notation/widgets/pinch_zoom_score_view.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

export 'package:score/features/notation/sheet_palette.dart';

class const ScoreSheet({
  super.key,
  required final SheetController controller,
  final EdgeInsets padding = const EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 8,
  ),

  final SheetPalette? palette,

  /// Whether a part is left out of the systems it only has rests in.
  final bool hideEmptyParts = false,
}) extends StatefulWidget {
  /// The narrowest window, in logical pixels, whose sheets are laid out like a
  /// page. The window and not the sheet: beside the side panel of a wide window
  /// a sheet can be narrow as well, but there the panel can be closed.
  static const double minPageWindowWidth = 600;

  @override
  State<ScoreSheet> createState() => _ScoreSheetState();
}

class _ScoreSheetState() extends State<ScoreSheet> {
  EngravingStyle? _applied;
  SheetController? _appliedTo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyStyle();
  }

  @override
  void didUpdateWidget(ScoreSheet old) {
    super.didUpdateWidget(old);
    _applyStyle();
  }

  SheetPalette get _palette =>
      widget.palette ??
      SheetPalette.forBrightness(Theme.of(context).brightness);

  void _applyStyle() {
    final style = _styleFor(_palette);
    final controller = widget.controller;
    if (style == _applied && identical(controller, _appliedTo)) {
      return;
    }
    _applied = style;
    _appliedTo = controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // The margin is the controller's. Setting another one here would have
        // the whole score engraved once more.
        controller.style = style.copyWith(
          pageMargin: controller.style.pageMargin,
        );
      }
    });
  }

  EngravingStyle _styleFor(SheetPalette palette) => EngravingStyle(
    hideEmptyParts: widget.hideEmptyParts,
    colors: NotationColors(
      ink: palette.ink,
      staffLines: palette.ink,
      editorial: palette.fadedInk,
      background: palette.paper,
      honourSourceColors: false,
    ),
    // The words of a score — title, part names, lyrics — in the font the rest
    // of the app is set in and ships with, rather than in whatever the
    // platform falls back to: on a phone that was Roboto already, on a desktop
    // it was the system's font, so the same score read differently there.
    fonts: const NotationFonts.all('Roboto'),
  );

  @override
  Widget build(BuildContext context) {
    final isNarrow =
        MediaQuery.sizeOf(context).width < ScoreSheet.minPageWindowWidth;
    widget.controller.isNarrow = isNarrow;
    // The last line can be scrolled clear of the bar the system draws over the
    // bottom of the screen. Held sideways a phone can have that bar, or its
    // camera, at the side: a page has its margin there, a narrow sheet has not.
    final covered = MediaQuery.paddingOf(context);
    final padding =
        widget.padding +
        EdgeInsets.only(
          left: isNarrow ? covered.left : 0,
          right: isNarrow ? covered.right : 0,
          bottom: covered.bottom,
        );
    // On a phone or a tablet the pinch is the sheet's own (see
    // PinchZoomScoreView for why the engraver's is not good enough there).
    //
    // **On the web the pinch is left as it was.** There it is right already, and
    // a second pinch of the app's own on top of the one that is there would only
    // fight it. A desktop keeps the engraver's view too: ctrl and the wheel, and
    // a trackpad's pinch, are what is used there, and those it does well.
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      return PinchZoomScoreView(
        controller: widget.controller,
        padding: padding,
        backgroundColor: _palette.paper,
      );
    }
    return MusicScoreView(
      controller: widget.controller,
      padding: padding,
      backgroundColor: _palette.paper,
    );
  }
}
