import 'package:material_ui/material_ui.dart';

class const SemitoneDownButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      icon: const Icon(Icons.remove),
      onPressed: onPressed,
    );
  }
}
