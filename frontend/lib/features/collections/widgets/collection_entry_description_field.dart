import 'package:material_ui/material_ui.dart';

class const CollectionEntryDescriptionField({
  super.key,
  required final String initialValue,

  required final bool enabled,
  required final ValueChanged<String> onSubmitted,
}) extends StatefulWidget {
  @override
  State<CollectionEntryDescriptionField> createState() =>
      _CollectionEntryDescriptionFieldState();
}

class _CollectionEntryDescriptionFieldState()
    extends State<CollectionEntryDescriptionField> {
  late final _controller = TextEditingController(text: widget.initialValue);

  late String _taken;

  late final FocusNode _focus = FocusNode()..addListener(_submitWhenLeft);

  void _submitWhenLeft() {
    if (!_focus.hasFocus) {
      _submit(_controller.text);
    }
  }

  @override
  void initState() {
    super.initState();
    _taken = widget.initialValue;
  }

  @override
  void didUpdateWidget(CollectionEntryDescriptionField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue &&
        _controller.text == _taken) {
      _controller.text = widget.initialValue;
      _taken = widget.initialValue;
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_submitWhenLeft);
    final value = _controller.text;
    if (value != _taken) {
      _taken = value;
      widget.onSubmitted(value);
    }
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _submit(String value) {
    if (value == _taken) {
      return;
    }
    _taken = value;
    widget.onSubmitted(value);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      enabled: widget.enabled,
      minLines: 1,
      maxLines: null,
      decoration: const InputDecoration(
        isDense: true,
        hintText: 'page 214, in the red folder, the arrangement we do',
      ),
      // Enter starts a new line, so leaving the field is what saves it. On a
      // phone a tap beside a field does not leave it by itself.
      onTapOutside: (_) => _focus.unfocus(),
    );
  }
}
