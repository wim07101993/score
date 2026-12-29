import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/annotations/pencil_color.dart';

class const PencilColorButton({
  super.key,
  required final PencilColor selected,
  required final void Function(PencilColor color) onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final plain = Theme.of(context).colorScheme.onSurface;
    return PopupMenuButton<PencilColor>(
      tooltip: 'Colour of the pencil',
      icon: Icon(Icons.circle, color: selected.color ?? plain),
      initialValue: selected,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final pencil in PencilColor.values)
          PopupMenuItem(
            value: pencil,
            child: Row(
              spacing: 12,
              children: [
                Icon(Icons.circle, color: pencil.color ?? plain),
                Expanded(child: Text(pencil.label)),
                if (pencil == selected) const Icon(Icons.check),
              ],
            ),
          ),
      ],
    );
  }
}
