import 'package:material_ui/material_ui.dart';

class const CollectionIsPublicSwitch({
  super.key,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Public'),
      subtitle: const Text(
        'Everyone who signs in can find the collection, read it and play from'
        ' it; changing it stays yours.',
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}
