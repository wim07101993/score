import 'package:material_ui/material_ui.dart';

class const UpdateScoreButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: onPressed,
      icon: const Icon(Icons.update),
      label: const Text('Update to the newest version'),
    );
  }
}
