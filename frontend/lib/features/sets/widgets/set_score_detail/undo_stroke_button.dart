import 'package:material_ui/material_ui.dart';

class const UndoStrokeButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Undo',
      icon: const Icon(Icons.undo),
      onPressed: onPressed,
    );
  }
}
