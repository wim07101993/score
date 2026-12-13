import 'package:material_ui/material_ui.dart';

class const RemoveEntryButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Take out of the set',
      icon: const Icon(Icons.close),
      onPressed: onPressed,
    );
  }
}
