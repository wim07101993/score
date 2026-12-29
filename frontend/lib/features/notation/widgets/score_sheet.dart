import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/annotations/annotations_controller.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/notation/sheet_palette.dart';
import 'package:score/features/notation/widgets/annotation_layer.dart';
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
  final SheetLayout layout = const SheetLayout(),

  /// What is pencilled on the music, for a sheet that can be drawn on.
  final AnnotationsController? annotations,
}) extends StatefulWidget {
  @override
  State<ScoreSheet> createState() => _ScoreSheetState();
}

class _ScoreSheetState() extends State<ScoreSheet> {
  EngravingStyle? _applied;
  SheetController? _appliedTo;

  final _scroll = ScrollController();

  /// How wide the music was laid out the last time.
  double? _laidOutWidth;

  /// The music at the top of the screen when the width changed, as a measure
  /// and how far below the top of its line the screen begins, in staff spaces.
  ///
  /// Held for as long as the reader stays at [_heldAt]. Found again after every
  /// change it would creep up: the measure is not always the first of its line,
  /// and a window that is resized or a side panel that slides changes the width
  /// many times over.
  ({int measure, double below})? _held;
  double? _heldAt;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyStyle();
  }

  @override
  void didUpdateWidget(ScoreSheet old) {
    super.didUpdateWidget(old);
    if (!identical(old.controller, widget.controller)) {
      _laidOutWidth = null;
      _heldAt = null;
    }
    _applyStyle();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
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
        // The margin and the size of the title are the controller's. Setting
        // others here would have the whole score engraved once more.
        controller.style = style.copyWith(
          pageMargin: controller.style.pageMargin,
          titleFontSize: controller.style.titleFontSize,
        );
      }
    });
  }

  EngravingStyle _styleFor(SheetPalette palette) => widget.layout.applyTo(
    EngravingStyle(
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
    ),
  );

  /// Lays the music out for a sheet of [size], scrolled so that the music that
  /// was at the top of the screen still is.
  void _layOut(Size size, EdgeInsets padding, double windowWidth) {
    final controller = widget.controller;
    final width = size.width - padding.horizontal;
    final widthBefore = _laidOutWidth;
    if (width <= 0) {
      return;
    }
    _laidOutWidth = width;
    if (widthBefore == null ||
        widthBefore == width ||
        !_scroll.hasClients ||
        _scroll.position.pixels <= 0) {
      controller.windowWidth = windowWidth;
      return;
    }

    final position = _scroll.position;
    if (position.pixels != _heldAt) {
      final before = controller.layoutFor(widthBefore);
      final y = (position.pixels - padding.top) / controller.staffSpace;
      final line = before.systems
          .where((system) => system.top + system.height > y)
          .firstOrNull;
      _held = line == null || line.measures.isEmpty
          ? null
          : (measure: line.measures.first.index, below: y - line.top);
    }

    controller.windowWidth = windowWidth;
    final held = _held;
    if (held == null) {
      return;
    }
    final after = controller.layoutFor(width);
    final line = after.systems
        .where(
          (system) => system.measures.any((slot) => slot.index == held.measure),
        )
        .firstOrNull;
    if (line == null) {
      return;
    }
    final staffSpace = controller.staffSpace;
    final scrollable =
        after.size.height * staffSpace + padding.vertical - size.height;
    // Corrected rather than jumped to, for the reason a pinch does: the scroll
    // view still has the size of the engraving before this one.
    position.correctPixels(
      (padding.top + (line.top + held.below) * staffSpace).clamp(
        0,
        math.max(0, scrollable),
      ),
    );
    _heldAt = position.pixels;
  }

  @override
  Widget build(BuildContext context) {
    // The music is kept clear of what the system draws over the edges of the
    // screen: its bar, which is at the side of a phone held sideways, and the
    // camera.
    final covered = MediaQuery.paddingOf(context);
    final padding = EdgeInsets.only(
      left: math.max(widget.padding.left, covered.left),
      top: widget.padding.top,
      right: math.max(widget.padding.right, covered.right),
      bottom: widget.padding.bottom + covered.bottom,
    );
    final windowWidth = MediaQuery.sizeOf(context).width;
    return LayoutBuilder(
      builder: (context, constraints) {
        _layOut(constraints.biggest, padding, windowWidth);
        final annotations = widget.annotations;
        if (annotations == null) {
          return _view(padding);
        }
        return ListenableBuilder(
          listenable: annotations,
          builder: (context, _) => _view(
            padding,
            isDrawing: annotations.isDrawing,
            overlay: AnnotationLayer(
              annotations: annotations,
              scoreController: widget.controller,
              scrollController: _scroll,
              padding: padding,
              movesMusic: !_hasOwnPinch,
              // A pencil is not as black as the print.
              plainColor: _palette.ink.withValues(alpha: 0.75),
              paper: _palette.paper,
            ),
          ),
        );
      },
    );
  }

  bool get _hasOwnPinch =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Widget _view(
    EdgeInsets padding, {
    bool isDrawing = false,
    Widget? overlay,
  }) {
    // On a phone or a tablet the pinch is the sheet's own (see
    // PinchZoomScoreView for why the engraver's is not good enough there).
    //
    // **On the web the pinch is left as it was.** There it is right already, and
    // a second pinch of the app's own on top of the one that is there would only
    // fight it. A desktop keeps the engraver's view too: ctrl and the wheel, and
    // a trackpad's pinch, are what is used there, and those it does well.
    if (_hasOwnPinch) {
      return PinchZoomScoreView(
        controller: widget.controller,
        padding: padding,
        backgroundColor: _palette.paper,
        scrollController: _scroll,
        overlay: overlay,
        scrollsWithTwoFingers: isDrawing,
      );
    }
    final view = MusicScoreView(
      controller: widget.controller,
      padding: padding,
      backgroundColor: _palette.paper,
      scrollController: _scroll,
    );
    return overlay == null
        ? view
        : Stack(
            fit: StackFit.passthrough,
            children: [
              view,
              Positioned.fill(child: overlay),
            ],
          );
  }
}
