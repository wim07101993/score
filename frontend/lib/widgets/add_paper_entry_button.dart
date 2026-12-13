import 'package:material_ui/material_ui.dart';

class const AddPaperEntryButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(onPressed: onPressed, child: const Text('Add'));
  }
}
