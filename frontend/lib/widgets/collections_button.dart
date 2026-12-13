import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/router.dart';

class const CollectionsButton({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Collections',
      icon: const Icon(Icons.library_music_outlined),
      onPressed: () => context.router.push(const CollectionsRoute()),
    );
  }
}
