import 'package:material_ui/material_ui.dart';

class const StartDrawingButton({
  super.key,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Draw on the score',
      icon: const Icon(Icons.draw_outlined),
      onPressed: onPressed,
    );
  }
}
