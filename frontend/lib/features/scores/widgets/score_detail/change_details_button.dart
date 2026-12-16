import 'package:material_ui/material_ui.dart';

class const ChangeDetailsButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.edit_outlined),
      label: const Text('Change the details'),
    );
  }
}
