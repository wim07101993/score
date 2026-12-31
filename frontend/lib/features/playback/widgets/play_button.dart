import 'package:material_ui/material_ui.dart';

class const PlayButton({
  super.key,
  final bool isPreparing = false,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isPreparing ? 'Getting the instruments ready' : 'Play',
      icon: isPreparing
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.play_arrow),
      onPressed: isPreparing ? null : onPressed,
    );
  }
}
