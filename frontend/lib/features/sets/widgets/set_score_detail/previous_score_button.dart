import 'package:material_ui/material_ui.dart';

class const PreviousScoreButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'The score before this one',
      icon: const Icon(Icons.chevron_left),
      onPressed: onPressed,
    );
  }
}
