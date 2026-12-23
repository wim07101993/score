import 'package:material_ui/material_ui.dart';

class const ChoosePosterButton({
  super.key,
  required final bool replacing,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add_photo_alternate_outlined),
      label: Text(replacing ? 'Replace the poster' : 'Put up a poster'),
    );
  }
}
