import 'package:material_ui/material_ui.dart';

class const AddScoreChip({
  super.key,
  required final String title,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ActionChip(label: Text(title), onPressed: onPressed);
  }
}
