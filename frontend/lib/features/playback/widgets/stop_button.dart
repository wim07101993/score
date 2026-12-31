import 'package:material_ui/material_ui.dart';

class const StopButton({
  super.key,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Stop',
      icon: const Icon(Icons.stop),
      onPressed: onPressed,
    );
  }
}
