import 'package:material_ui/material_ui.dart';

class const PaperEntryField({
  super.key,
  required final TextEditingController controller,
  required final FocusNode focusNode,
  required final ValueChanged<String> onChanged,
  required final ValueChanged<String> onSubmitted,
  final String hintText = 'Blue Bossa — page 62',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      decoration: InputDecoration(
        isDense: true,
        hintText: hintText,
      ),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }
}
