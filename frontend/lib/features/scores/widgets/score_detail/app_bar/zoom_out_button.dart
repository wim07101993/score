import 'package:material_ui/material_ui.dart';

class const ZoomOutButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Smaller',
      icon: const Icon(Icons.zoom_out),
      onPressed: onPressed,
    );
  }
}
