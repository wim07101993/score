import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/router.dart';

class const SetsButton({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Sets',
      icon: const Icon(Icons.queue_music),
      onPressed: () => context.router.push(const SetsRoute()),
    );
  }
}
