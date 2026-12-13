import 'package:material_ui/material_ui.dart';

class const MoveEntryDownButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Move down',
      icon: const Icon(Icons.arrow_downward),
      onPressed: onPressed,
    );
  }
}
