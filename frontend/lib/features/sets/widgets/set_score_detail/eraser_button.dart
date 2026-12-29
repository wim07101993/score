import 'package:material_ui/material_ui.dart';

class const EraserButton({
  super.key,
  required final bool isErasing,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Erase',
      isSelected: isErasing,
      icon: const Icon(Icons.auto_fix_normal_outlined),
      selectedIcon: const Icon(Icons.auto_fix_normal),
      style: isErasing
          ? IconButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
            )
          : null,
      onPressed: onPressed,
    );
  }
}
