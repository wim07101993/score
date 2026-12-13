import 'package:material_ui/material_ui.dart';

class const SideBarButton({
  super.key,
  required final bool open,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: open ? 'Close the details' : 'Open the details',
      icon: Icon(open ? Icons.view_sidebar : Icons.view_sidebar_outlined),
      onPressed: onPressed,
    );
  }
}
