import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/annotations/annotations_controller.dart';
import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/notation/annotations/stroke_placement.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

/// What is pencilled on a score, laid over the view that shows the score, and
/// the drawing of it while the pencil is in hand.
///
/// A finger draws until there is a pen. From then on the pen draws, and the
/// fingers scroll as they always do; a hand that rests on the screen while the
/// pen is down does nothing. Without a pen it takes two fingers to move the
/// music, and the start of a line the first of them made is dropped.
class const AnnotationLayer({
  super.key,
  required final AnnotationsController annotations,

  /// The score underneath, and how the view of it is scrolled and padded.
  required final ScoreController scoreController,
  required final ScrollController scrollController,
  required final EdgeInsets padding,

  /// What the plain pencil draws with.
  required final Color plainColor,

  /// The page, which every other colour is darkened by.
  required final Color paper,

  /// Whether two fingers move and zoom the music from here, as the engraver's
  /// view would if it saw them: the ones that draw are kept from it. The app's
  /// own pinch sees them all, and needs no help.
  required final bool movesMusic,
}) extends StatefulWidget {
  @override
  State<AnnotationLayer> createState() => _AnnotationLayerState();
}

class _AnnotationLayerState() extends State<AnnotationLayer> {
  /// How long after a stroke, and how near to it in staff spaces, the next one
  /// is taken for more of the same: another letter, or the other half of a
  /// cross.
  static const _companionWithin = Duration(milliseconds: 1500);
  static const double _companionDistance = 2;

  ScoreLayout? _layout;
  List<Stroke>? _placedStrokes;
  List<({Stroke stroke, List<Offset> points})> _placed = const [];

  /// The points of the line that is being drawn, on the page.
  final _line = ValueNotifier<List<Offset>>(const []);

  /// Where each finger is, by pointer.
  final Map<int, Offset> _fingers = {};

  /// How far apart two fingers were when the second landed, and the zoom then.
  ({double span, double zoom})? _pinch;
  bool _hasPen = false;

  /// What is drawing or erasing.
  PointerDownEvent? _pencil;
  bool _isPencilErasing = false;

  ({Stroke stroke, Rect bounds, Duration end, ScoreLayout layout})? _previous;

  AnnotationsController get _annotations => widget.annotations;

  @override
  void didUpdateWidget(AnnotationLayer old) {
    super.didUpdateWidget(old);
    if (!identical(old.annotations, _annotations)) {
      _drop();
      _previous = null;
    }
  }

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  static bool _isPen(PointerEvent event) =>
      event.kind == PointerDeviceKind.stylus ||
      event.kind == PointerDeviceKind.invertedStylus;

  /// Whether [event] is kept from the view underneath, which would scroll.
  bool _takes(PointerDownEvent event) => switch (event.kind) {
    PointerDeviceKind.touch => !_hasPen || _pencil != null,
    PointerDeviceKind.mouse => event.buttons == kPrimaryButton,
    PointerDeviceKind.stylus || PointerDeviceKind.invertedStylus => true,
    _ => false,
  };

  Offset _onPage(Offset local) {
    final scroll = widget.scrollController;
    final scrolled = scroll.hasClients ? scroll.offset : 0.0;
    return Offset(
          local.dx - widget.padding.left,
          local.dy + scrolled - widget.padding.top,
        ) /
        widget.scoreController.staffSpace;
  }

  void _down(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.touch) {
      _fingers[event.pointer] = event.localPosition;
      _pinch = null;
      if (_fingers.length > 1 && _pencil?.kind == PointerDeviceKind.touch) {
        _drop();
      }
      if (_hasPen || _fingers.length > 1) {
        return;
      }
    } else if (_isPen(event)) {
      _hasPen = true;
      _drop();
    }
    if (_pencil != null || !_takes(event)) {
      return;
    }

    _pencil = event;
    _isPencilErasing =
        _annotations.isErasing ||
        event.kind == PointerDeviceKind.invertedStylus;
    if (_isPencilErasing) {
      _annotations.startErasure();
      _eraseAt(event.localPosition);
    } else {
      _line.value = [_onPage(event.localPosition)];
    }
  }

  void _move(PointerMoveEvent event) {
    if (_fingers.containsKey(event.pointer)) {
      if (widget.movesMusic && !_hasPen && _fingers.length == 2) {
        _moveMusic(event);
      }
      _fingers[event.pointer] = event.localPosition;
    }
    if (event.pointer != _pencil?.pointer) {
      return;
    }
    if (_isPencilErasing) {
      _eraseAt(event.localPosition);
    } else {
      _line.value = [..._line.value, _onPage(event.localPosition)];
    }
  }

  void _moveMusic(PointerMoveEvent event) {
    final controller = widget.scoreController;
    double span() => (_fingers.values.first - _fingers.values.last).distance;
    final pinch = _pinch ??= (span: span(), zoom: controller.zoom);
    final before = _fingers[event.pointer]!;
    _fingers[event.pointer] = event.localPosition;

    // Two fingers that scroll never stay exactly as far apart.
    if (pinch.span > 0 &&
        ((span() - pinch.span).abs() > kTouchSlop ||
            controller.zoom != pinch.zoom)) {
      controller.zoom = pinch.zoom * span() / pinch.span;
    }
    final scroll = widget.scrollController;
    if (scroll.hasClients) {
      // The point between the fingers moves half as far as either of them.
      final offset = scroll.offset - (event.localPosition - before).dy / 2;
      scroll.jumpTo(
        offset.clamp(
          scroll.position.minScrollExtent,
          scroll.position.maxScrollExtent,
        ),
      );
    }
  }

  void _up(PointerUpEvent event) {
    _fingers.remove(event.pointer);
    _pinch = null;
    final pencil = _pencil;
    if (event.pointer != pencil?.pointer) {
      return;
    }
    final layout = _layout;
    final line = _line.value;
    _drop();
    if (line.isEmpty || layout == null) {
      return;
    }

    final bounds = boundsOfPoints(line);
    final previous = _previous;
    final isMoreOfTheSame =
        previous != null &&
        identical(previous.layout, layout) &&
        pencil!.timeStamp - previous.end < _companionWithin &&
        previous.bounds
            .inflate(_companionDistance)
            .overlaps(
              bounds.inflate(0.01),
            ) &&
        _annotations.strokes.contains(previous.stroke);
    final stroke = layout.strokeThrough(
      simplifiedLine(line, tolerance: 0.04),
      companion: isMoreOfTheSame ? previous.stroke : null,
      color: _annotations.color.color,
    );
    if (stroke == null) {
      return;
    }
    _previous = (
      stroke: stroke,
      bounds: bounds,
      end: event.timeStamp,
      layout: layout,
    );
    _annotations.add(stroke);
  }

  void _cancel(PointerCancelEvent event) {
    _fingers.remove(event.pointer);
    _pinch = null;
    if (event.pointer == _pencil?.pointer) {
      _drop();
    }
  }

  void _drop() {
    _pencil = null;
    _line.value = const [];
  }

  void _eraseAt(Offset local) {
    final layout = _layout;
    if (layout == null) {
      return;
    }
    final at = _onPage(local);
    // Small music is not harder to erase from than large.
    final reach = math.max(0.5, 10 / widget.scoreController.staffSpace);
    _annotations.erase({
      for (final (:stroke, :points) in _placedOn(layout))
        if (distanceToLine(at, points) <= reach) stroke,
    });
  }

  List<({Stroke stroke, List<Offset> points})> _placedOn(ScoreLayout layout) {
    final strokes = _annotations.strokes;
    if (!identical(layout, _layout) || !identical(strokes, _placedStrokes)) {
      _layout = layout;
      _placedStrokes = strokes;
      _placed = [
        for (final stroke in strokes)
          if (layout.pagePointsOf(stroke) case final points?)
            (stroke: stroke, points: points),
      ];
    }
    return _placed;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.scoreController, _annotations]),
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth - widget.padding.horizontal;
          if (width <= 0) {
            return const SizedBox.shrink();
          }
          // The very layout the view underneath draws, which asks for the same
          // width.
          final layout = widget.scoreController.layoutFor(width);
          final drawing = RepaintBoundary(
            child: ClipRect(
              child: CustomPaint(
                size: Size.infinite,
                painter: _PencilPainter(
                  strokes: _placedOn(layout),
                  line: _line,
                  scroll: widget.scrollController,
                  padding: widget.padding,
                  staffSpace: widget.scoreController.staffSpace,
                  lineColor: _annotations.color.color,
                  plainColor: widget.plainColor,
                  paper: widget.paper,
                ),
              ),
            ),
          );
          if (!_annotations.isDrawing) {
            return IgnorePointer(child: drawing);
          }
          return Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _cancel,
            child: RawGestureDetector(
              behavior: HitTestBehavior.translucent,
              gestures: {
                _PencilRecognizer:
                    GestureRecognizerFactoryWithHandlers<_PencilRecognizer>(
                      () => _PencilRecognizer(takes: _takes),
                      (_) {},
                    ),
              },
              child: IgnorePointer(child: drawing),
            ),
          );
        },
      ),
    );
  }
}

/// Wins every pointer that draws from the scroll view at once, before it has
/// moved far enough to be anything.
class _PencilRecognizer({
  required final bool Function(PointerDownEvent event) takes,
}) extends EagerGestureRecognizer {
  @override
  bool isPointerAllowed(PointerDownEvent event) => takes(event);
}

class _PencilPainter({
  required final List<({Stroke stroke, List<Offset> points})> strokes,
  required final ValueNotifier<List<Offset>> line,
  required final ScrollController scroll,
  required final EdgeInsets padding,
  required final double staffSpace,
  required final Color? lineColor,
  required final Color plainColor,
  required final Color paper,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([line, scroll]));

  /// In staff spaces: thicker than a stem, thinner than a beam.
  static const double _lineWidth = 0.28;

  @override
  void paint(Canvas canvas, Size size) {
    final scrolled = scroll.hasClients ? scroll.offset : 0.0;
    canvas
      ..translate(padding.left, padding.top - scrolled)
      ..scale(staffSpace);
    final visible = Rect.fromLTWH(
      -padding.left / staffSpace,
      (scrolled - padding.top) / staffSpace,
      size.width / staffSpace,
      size.height / staffSpace,
    ).inflate(1);
    for (final (:stroke, :points) in strokes) {
      if (boundsOfPoints(points).inflate(_lineWidth).overlaps(visible)) {
        _draw(canvas, points, _onPaper(stroke.color));
      }
    }
    if (line.value.isNotEmpty) {
      _draw(canvas, line.value, _onPaper(lineColor));
    }
  }

  /// Ink takes away light the paper would give back. A colour painted as it is
  /// would be as bright as a page that is turned down, and not be seen on it.
  Color _onPaper(Color? color) => color == null
      ? plainColor
      : Color.from(
          alpha: 1,
          red: color.r * paper.r,
          green: color.g * paper.g,
          blue: color.b * paper.b,
        );

  void _draw(Canvas canvas, List<Offset> points, Color color) {
    if (points.length == 1) {
      canvas.drawCircle(points.single, _lineWidth, Paint()..color = color);
      return;
    }
    // Rounded between the points, which are only where the hand turned.
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final middle = (points[i] + points[i + 1]) / 2;
      path.quadraticBezierTo(points[i].dx, points[i].dy, middle.dx, middle.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _lineWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PencilPainter old) => true;
}
