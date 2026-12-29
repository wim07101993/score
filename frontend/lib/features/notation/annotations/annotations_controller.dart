import 'package:flutter/foundation.dart';
import 'package:score/features/notation/annotations/pencil_color.dart';
import 'package:score/features/notation/annotations/stroke.dart';

/// What is pencilled on a score, and the pencil: whether it is in hand, and
/// which end of it is down.
class AnnotationsController({
  List<Stroke> strokes = const [],
}) extends ChangeNotifier {
  List<Stroke> _strokes = strokes;
  final List<List<Stroke>> _before = [];
  bool _isDrawing = false;
  bool _isErasing = false;
  PencilColor _color = PencilColor.plain;
  bool _isNewErasure = false;

  /// In the order they were drawn. Another list after every change.
  List<Stroke> get strokes => _strokes;

  /// Whether a finger or a pen on the score draws, rather than scrolls.
  bool get isDrawing => _isDrawing;

  bool get isErasing => _isErasing;

  /// What the next stroke is drawn with.
  PencilColor get color => _color;

  bool get canUndo => _before.isNotEmpty;

  void startDrawing({PencilColor color = PencilColor.plain}) {
    _isDrawing = true;
    _color = color;
    _isErasing = false;
    notifyListeners();
  }

  void stopDrawing() {
    _isDrawing = false;
    notifyListeners();
  }

  void toggleEraser() {
    _isErasing = !_isErasing;
    notifyListeners();
  }

  /// Takes another pencil, which also puts the eraser down.
  void pickColor(PencilColor color) {
    _color = color;
    _isErasing = false;
    notifyListeners();
  }

  void add(Stroke stroke) => _change([..._strokes, stroke]);

  /// Everything that is [erase]d from here on is undone at once.
  void startErasure() => _isNewErasure = true;

  void erase(Set<Stroke> erased) {
    final left = _strokes
        .where((stroke) => !erased.contains(stroke))
        .toList(growable: false);
    if (left.length == _strokes.length) {
      return;
    }
    if (_isNewErasure) {
      _isNewErasure = false;
      _change(left);
    } else {
      _strokes = left;
      notifyListeners();
    }
  }

  void undo() {
    if (_before.isEmpty) {
      return;
    }
    _strokes = _before.removeLast();
    notifyListeners();
  }

  /// Shows what was drawn somewhere else. What was done here before cannot be
  /// undone any more: that would take away what was drawn there.
  void replaceStrokes(List<Stroke> strokes) {
    _strokes = strokes;
    _before.clear();
    notifyListeners();
  }

  void _change(List<Stroke> strokes) {
    _before.add(_strokes);
    _strokes = strokes;
    notifyListeners();
  }
}
