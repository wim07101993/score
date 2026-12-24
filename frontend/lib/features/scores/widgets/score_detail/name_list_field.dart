import 'package:material_ui/material_ui.dart';

/// A list of names — the composers of a score, its tags — that names are added
/// to one at a time and taken out of by their own cross.
///
/// What is typed is added when it is submitted, and also when the field is
/// left: a name typed and then walked away from was meant to be in the list.
/// A name that is blank or already in it adds nothing. One that [validator] has
/// something against is not added either: it stays where it was typed, with what
/// is wrong with it underneath.
class const NameListField({
  super.key,
  required final String label,
  required final String hintText,
  required final List<String> names,
  required final ValueChanged<List<String>> onChanged,
  final FormFieldValidator<String>? validator,
}) extends StatefulWidget {
  @override
  State<NameListField> createState() => _NameListFieldState();
}

class _NameListFieldState() extends State<NameListField> {
  final _typed = TextEditingController();
  late final _focus = FocusNode()..addListener(_addWhenLeft);
  String? _error;

  void _addWhenLeft() {
    if (!_focus.hasFocus) {
      _add();
    }
  }

  void _add() {
    final name = _typed.text.trim();
    final error = name.isEmpty ? null : widget.validator?.call(name);
    if (error != _error) {
      setState(() => _error = error);
    }
    if (name.isEmpty || error != null) {
      return;
    }
    _typed.clear();
    if (!widget.names.contains(name)) {
      widget.onChanged([...widget.names, name]);
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_addWhenLeft)
      ..dispose();
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          widget.label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.outline,
          ),
        ),
        if (widget.names.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final name in widget.names)
                InputChip(
                  label: Text(name),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  deleteButtonTooltipMessage: 'Take $name out',
                  onDeleted: () => widget.onChanged([
                    for (final other in widget.names)
                      if (other != name) other,
                  ]),
                ),
            ],
          ),
        TextField(
          controller: _typed,
          focusNode: _focus,
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hintText,
            errorText: _error,
            suffixIcon: IconButton(
              tooltip: 'Add',
              icon: const Icon(Icons.add),
              onPressed: _add,
            ),
          ),
          // Not left on submitting: names are added one after another.
          onEditingComplete: _add,
        ),
      ],
    );
  }
}
