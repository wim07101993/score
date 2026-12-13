import 'package:material_ui/material_ui.dart';

class const ShowAllPartsButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextButton(onPressed: onPressed, child: const Text('show all'));
  }
}
