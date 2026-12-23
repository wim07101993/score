import 'package:material_ui/material_ui.dart';

class const EntryDescriptionField({
  super.key,
  required final String initialValue,
  required final bool enabled,
  required final ValueChanged<String> onSubmitted,
}) extends StatefulWidget {
  @override
  State<EntryDescriptionField> createState() => _EntryDescriptionFieldState();
}

class _EntryDescriptionFieldState() extends State<EntryDescriptionField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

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
  void didUpdateWidget(EntryDescriptionField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        _controller.text == _taken) {
      _controller.text = widget.initialValue;
      _taken = widget.initialValue;
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_submitWhenLeft);
    _submit(_controller.text);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _submit(String text) {
    if (text == _taken) {
      return;
    }
    _taken = text;
    widget.onSubmitted(text);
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
        hintText: 'capo 2, second verse only, straight into the next',
      ),
      // Enter starts a new line, so leaving the field is what saves it. On a
      // phone a tap beside a field does not leave it by itself.
      onTapOutside: (_) => _focus.unfocus(),
    );
  }
}
