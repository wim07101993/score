import 'package:material_ui/material_ui.dart';

class const TakePosterDownButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.hide_image_outlined),
      label: const Text('Take it down'),
    );
  }
}
