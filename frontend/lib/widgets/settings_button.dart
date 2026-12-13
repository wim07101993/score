import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/router.dart';

class const SettingsButton({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Settings',
      icon: const Icon(Icons.settings_outlined),
      onPressed: () => context.router.push(const SettingsRoute()),
    );
  }
}
