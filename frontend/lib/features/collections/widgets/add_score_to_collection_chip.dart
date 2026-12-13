import 'package:material_ui/material_ui.dart';

class const AddScoreToCollectionChip({
  super.key,
  required final String title,
  required final bool alreadyIn,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: alreadyIn ? const Icon(Icons.check, size: 18) : null,
      label: Text(title),
      tooltip: alreadyIn ? 'Already in this collection' : null,
      onPressed: onPressed,
    );
  }
}
