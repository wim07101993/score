import 'package:material_ui/material_ui.dart';

class const StopDrawingButton({
  super.key,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Stop drawing',
      icon: const Icon(Icons.check),
      onPressed: onPressed,
    );
  }
}
