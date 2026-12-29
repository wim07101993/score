import 'package:material_ui/material_ui.dart';

class const CollectionEntryTitleField({
  super.key,
  required final String initialValue,

  /// What the piece is called when nothing is written here. Null while its
  /// score is not on this device.
  required final String? scoreTitle,
  required final bool enabled,

  /// Answers whether it was written. What was not is written again the next
  /// time the field is left.
  required final Future<bool> Function(String value) onSubmitted,
}) extends StatefulWidget {
  @override
  State<CollectionEntryTitleField> createState() =>
      CollectionEntryTitleFieldState();
}

class CollectionEntryTitleFieldState()
    extends State<CollectionEntryTitleField> {
  late final _controller = TextEditingController(text: widget.initialValue);

  /// What the server has, or will have once it answers. Null after a write
  /// that failed: it may have been stored all the same, with only the answer
  /// lost.
  String? _taken;

  /// An answer to one of these may be followed by that to a later one, so what
  /// is stored meanwhile is not shown over what was typed.
  int _unansweredWrites = 0;
  late Future<bool> _lastAnswer;

  late final FocusNode _focus = FocusNode()..addListener(_submitWhenLeft);

  late final AppLifecycleListener _lifecycle;

  void _submitWhenLeft() {
    if (!_focus.hasFocus) {
      submit();
    }
  }

  /// A title is stored without the spaces around it.
  String get _typed => _controller.text.trim();

  /// Answers whether what is typed is stored.
  Future<bool> submit() {
    if (_typed != _taken) {
      return _lastAnswer = _write(_typed);
    }
    return _unansweredWrites == 0 ? Future.value(true) : _lastAnswer;
  }

  @override
  void initState() {
    super.initState();
    _taken = widget.initialValue;
    // Put away, the app may be ended without this being disposed.
    _lifecycle = AppLifecycleListener(
      onHide: submit,
      onPause: submit,
    );
  }

  @override
  void didUpdateWidget(CollectionEntryTitleField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue &&
        _unansweredWrites == 0 &&
        (_typed == _taken || _typed == widget.initialValue)) {
      // Setting it moves the cursor, also when it is the same text.
      if (_typed != widget.initialValue) {
        _controller.text = widget.initialValue;
      }
      _taken = widget.initialValue;
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_submitWhenLeft);
    _lifecycle.dispose();
    submit();
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _write(String value) async {
    final storedBefore = widget.initialValue;
    _taken = value;
    _unansweredWrites++;
    final written = await widget.onSubmitted(value);
    _unansweredWrites--;
    if (!written && _taken == value) {
      final cameInMeanwhile =
          widget.initialValue != storedBefore && widget.initialValue == value;
      _taken = cameInMeanwhile ? value : null;
    }
    return written;
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      enabled: widget.enabled,
      decoration: InputDecoration(
        isDense: true,
        labelText: 'Title in this collection',
        hintText: widget.scoreTitle,
        // The title of the score is what the piece is called for now, so it
        // is there to be read without going into the field.
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      onSubmitted: (_) => submit(),
      // On a phone a tap beside a field does not leave it by itself.
      onTapOutside: (_) => _focus.unfocus(),
    );
  }
}
