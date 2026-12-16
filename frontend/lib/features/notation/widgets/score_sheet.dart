import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/sheet_palette.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

export 'package:score/features/notation/sheet_palette.dart';

class const ScoreSheet({
  super.key,
  required final ScoreController controller,
  final EdgeInsets padding = const EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 8,
  ),

  final SheetPalette? palette,
}) extends StatefulWidget {
  @override
  State<ScoreSheet> createState() => _ScoreSheetState();
}

/// The sheet, and on a phone or a tablet the pinch on it.
///
/// **A pinch is the zoom the buttons set,** and the zoom re-engraves: it
/// changes how many staff spaces fit across the sheet, so the music reflows
/// into fewer, larger measures a line rather than running off the side of the
/// screen. A player who pinches a score to a size they can read from the stand
/// wants it at that size the next time it is opened, which is what the zoom
/// kept with the view is for; and a score that stays as wide as the screen is
/// one that is read with one finger going down it, with no sideways panning
/// in between, which is what a player has a free finger for.
///
/// The engraver's view pinches by setting that zoom on every frame of the
/// gesture, which on a tablet is not a pinch anybody would want:
///
/// - Every frame of it engraves the whole score again, so the music jumps
///   between sizes as fast as the tablet can engrave rather than following
///   the fingers.
/// - It grows from the top of the scroll view, not from between the fingers:
///   the scroll offset is kept in pixels while everything above it grows, so
///   the music that was under the fingers is somewhere else at the end.
/// - Its scale recogniser sits above the scroll view and races the scroll's
///   drag recogniser in the gesture arena for every finger. The scroll needs
///   one finger to move the touch slop, the pinch needs the fingers to spread
///   further than that; and Android hands the app its own touch slop, about 8
///   pixels where the web and a desktop get 18. So on the Android app a pinch
///   whose first finger moves before the second lands, or whose one finger
///   stays put while the other moves, is a scroll and not a pinch at all.
///
/// So on a phone or a tablet the sheet pinches by itself. It counts the
/// fingers with a [Listener], which is not in the arena and so loses no race:
/// once two are down the scroll is told to stand still, and the sheet as it is
/// drawn is magnified under the fingers and follows them, which costs nothing
/// a frame because nothing is engraved. When fewer than two are left the zoom
/// is set to what the pinch came to, the score is engraved once at it, and the
/// scroll is moved so that the line that was under the fingers is under them
/// still.
///
/// **On the web the pinch is left as it was.** There it is right already, and
/// a second pinch of the app's own on top of the one that is there would only
/// fight it. A desktop keeps the engraver's view too: ctrl and the wheel, and
/// a trackpad's pinch, are what is used there, and those it does well.
class _ScoreSheetState() extends State<ScoreSheet> {
  SheetPalette? _applied;
  ScoreController? _appliedTo;

  /// The scroll the sheet sits in, held here so that a pinch can stop it and
  /// put it where the music under the fingers ends up.
  final _scroll = ScrollController();

  /// Where each finger on the sheet is, by pointer.
  final Map<int, Offset> _fingers = {};

  bool _isPinching = false;

  /// How the sheet is magnified while a pinch is under way: a point of it at
  /// `p` is on screen at `p * _scale + _shift`.
  double _scale = 1;
  Offset _shift = Offset.zero;

  /// The point between the fingers, the last time two or more were down.
  Offset _focal = Offset.zero;

  /// What the pinch is measured from: the point of the sheet that was between
  /// the fingers, how far apart they were and how large the sheet was, when the
  /// pinch began or the last time a finger joined or left it.
  Offset _sheetAtStart = Offset.zero;
  double _spanAtStart = 0;
  double _scaleAtStart = 1;

  /// Whether the sheet does the pinching itself, rather than the engraver's
  /// view (a desktop) or the browser (the web).
  bool get _pinchIsOurs =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyPalette();
  }

  @override
  void didUpdateWidget(ScoreSheet old) {
    super.didUpdateWidget(old);
    _applyPalette();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  SheetPalette get _palette =>
      widget.palette ??
      SheetPalette.forBrightness(Theme.of(context).brightness);

  void _applyPalette() {
    final palette = _palette;
    final controller = widget.controller;
    if (palette == _applied && identical(controller, _appliedTo)) {
      return;
    }
    _applied = palette;
    _appliedTo = controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.style = _styleFor(palette);
      }
    });
  }

  EngravingStyle _styleFor(SheetPalette palette) => EngravingStyle(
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

  Offset get _focalPoint {
    var sum = Offset.zero;
    for (final finger in _fingers.values) {
      sum += finger;
    }
    return sum / _fingers.length.toDouble();
  }

  /// How far the fingers are from the point between them, on average.
  double get _span {
    final focal = _focalPoint;
    var sum = 0.0;
    for (final finger in _fingers.values) {
      sum += (finger - focal).distance;
    }
    return sum / _fingers.length;
  }

  void _fingerDown(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.touch) {
      return;
    }
    _fingers[event.pointer] = event.localPosition;
    if (_fingers.length < 2) {
      return;
    }
    if (!_isPinching) {
      // Two fingers on the sheet are a pinch and nothing else. A scroll
      // already under way — the first finger's, or a fling — would carry the
      // music along underneath a magnification that is meant to be holding it
      // still; jumping to where it is ends it there. One that has not started
      // yet is kept from starting by the scroll's physics, below.
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.offset);
      }
      setState(() => _isPinching = true);
    }
    _measureFromHere();
  }

  void _fingerMoved(PointerMoveEvent event) {
    if (!_fingers.containsKey(event.pointer)) {
      return;
    }
    _fingers[event.pointer] = event.localPosition;
    if (_isPinching) {
      _followFingers();
    }
  }

  void _fingerLifted(PointerEvent event) {
    if (_fingers.remove(event.pointer) == null || !_isPinching) {
      return;
    }
    if (_fingers.length >= 2) {
      _measureFromHere();
    } else {
      _settle();
    }
  }

  /// Starts measuring the pinch again from the fingers that are down now, so
  /// that a finger joining or leaving it does not make the sheet jump.
  void _measureFromHere() {
    _focal = _focalPoint;
    _sheetAtStart = (_focal - _shift) / _scale;
    _spanAtStart = _span;
    _scaleAtStart = _scale;
  }

  void _followFingers() {
    final controller = widget.controller;
    final size = context.size!;
    final focal = _focalPoint;
    final span = _span;
    // Within the zoom the buttons are held to, so that the size the fingers
    // let go at is the size that is engraved.
    final scale = (_spanAtStart > 0 ? _scaleAtStart * span / _spanAtStart : 1.0)
        .clamp(
          controller.minZoom / controller.zoom,
          controller.maxZoom / controller.zoom,
        );
    // The point of the sheet that was between the fingers stays between them,
    // but no edge of the sheet is pulled into view past the edge of the
    // screen: there is nothing drawn beyond it to show. Made smaller than the
    // screen, the sheet stays inside it instead.
    final shift = focal - _sheetAtStart * scale;
    final roomX = size.width * (1 - scale);
    final roomY = size.height * (1 - scale);
    setState(() {
      _focal = focal;
      _scale = scale;
      _shift = Offset(
        shift.dx.clamp(math.min(0, roomX), math.max(0, roomX)),
        shift.dy.clamp(math.min(0, roomY), math.max(0, roomY)),
      );
    });
  }

  /// Ends the pinch: engraves the score at the zoom it came to, and scrolls it
  /// so that the music between the fingers stays there.
  void _settle() {
    final controller = widget.controller;
    final sheetAtFocal = (_focal - _shift) / _scale;
    final zoom = controller.zoom * _scale;
    setState(() {
      _isPinching = false;
      _scale = 1;
      _shift = Offset.zero;
    });
    if (zoom == controller.zoom || !_scroll.hasClients) {
      controller.zoom = zoom;
      return;
    }

    // Where the music under the fingers is in the engraving on screen, in
    // staff spaces: the line it is on, the measure in that line, and how far
    // below the top of the line it is.
    final padding = widget.padding;
    final width = context.size!.width - padding.horizontal;
    final position = _scroll.position;
    final before = controller.layoutFor(width);
    final page = Offset(
      (sheetAtFocal.dx - padding.left) / controller.staffSpace,
      (sheetAtFocal.dy + position.pixels - padding.top) / controller.staffSpace,
    );
    final line =
        before.systems.where((system) => system.top <= page.dy).lastOrNull ??
        before.systems.firstOrNull;
    final measure = line?.measureAtX(page.dx);

    // And the same in the engraving at the new zoom. The measures are wrapped
    // into different lines there, so what is kept in place is the line that
    // measure ended up on.
    controller.zoom = zoom;
    final after = controller.layoutFor(width);
    final lineAfter = measure == null
        ? null
        : after.systems
              .where(
                (system) => system.measures.any(
                  (slot) => slot.index == measure.index,
                ),
              )
              .firstOrNull;
    final y = line == null || lineAfter == null
        ? page.dy
        : lineAfter.top + page.dy - line.top;
    final staffSpace = controller.staffSpace;
    final scrollable =
        after.size.height * staffSpace +
        padding.vertical -
        position.viewportDimension;
    // Corrected rather than jumped to: the new engraving is not laid out
    // until the frame that is coming, and a jump now would be checked against
    // the old one, which may be too short to scroll that far, and pulled back.
    position.correctPixels(
      (padding.top + y * staffSpace - _focal.dy).clamp(
        0,
        math.max(0, scrollable),
      ),
    );
  }

  void _wheeled(PointerSignalEvent event) {
    // Ctrl and the wheel zoom, as the engraver's view has them do; turning its
    // gestures off for the pinch turned this off with them.
    if (event is! PointerScrollEvent) {
      return;
    }
    final keys = HardwareKeyboard.instance;
    if (!keys.isControlPressed && !keys.isMetaPressed) {
      return;
    }
    final controller = widget.controller;
    controller.zoom = controller.zoom * (event.scrollDelta.dy > 0 ? 0.9 : 1.1);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    if (!_pinchIsOurs) {
      return MusicScoreView(
        controller: widget.controller,
        padding: widget.padding,
        backgroundColor: palette.paper,
      );
    }

    final scrolling = ScrollConfiguration.of(context);
    return Listener(
      onPointerDown: _fingerDown,
      onPointerMove: _fingerMoved,
      onPointerUp: _fingerLifted,
      onPointerCancel: _fingerLifted,
      onPointerSignal: _wheeled,
      child: ColoredBox(
        color: palette.paper,
        child: ClipRect(
          child: Transform(
            transform: Matrix4.diagonal3Values(_scale, _scale, 1)
              ..setTranslationRaw(_shift.dx, _shift.dy, 0),
            // The engraving is painted once and magnified while the fingers
            // move, rather than painted again on every frame of the pinch.
            child: RepaintBoundary(
              child: ScrollConfiguration(
                // Not to be scrolled while it is pinched: fingers that landed
                // together, before either moved far enough to start a scroll,
                // could still start one in the middle of the pinch.
                behavior: _isPinching
                    ? scrolling.copyWith(
                        physics: const NeverScrollableScrollPhysics(),
                      )
                    : scrolling,
                child: MusicScoreView(
                  controller: widget.controller,
                  padding: widget.padding,
                  backgroundColor: palette.paper,
                  scrollController: _scroll,
                  enableZoomGestures: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
