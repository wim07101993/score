import 'package:material_ui/material_ui.dart';

class const HideEmptyPartsCard({
  super.key,
  required final bool hide,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        secondary: const Icon(Icons.unfold_less_outlined),
        title: const Text('Hide empty parts'),
        subtitle: const Text(
          'Leave a part out of the lines of music it only has rests in. This'
          ' goes for every score on this device.',
        ),
        value: hide,
        onChanged: onChanged,
      ),
    );
  }
}
