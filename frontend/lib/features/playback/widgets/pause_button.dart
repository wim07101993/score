import 'package:material_ui/material_ui.dart';

class const PauseButton({
  super.key,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Pause',
      icon: const Icon(Icons.pause),
      onPressed: onPressed,
    );
  }
}
