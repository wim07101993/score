import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/router.dart';

class const ProfileButton({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Profile',
      icon: const Icon(Icons.person_outline),
      onPressed: () => context.router.push(const ProfileRoute()),
    );
  }
}
