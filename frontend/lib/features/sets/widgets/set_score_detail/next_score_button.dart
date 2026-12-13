import 'package:material_ui/material_ui.dart';

class const NextScoreButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'The score after this one',
      icon: const Icon(Icons.chevron_right),
      onPressed: onPressed,
    );
  }
}
