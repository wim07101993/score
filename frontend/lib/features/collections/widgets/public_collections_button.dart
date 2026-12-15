import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/router.dart';

class const PublicCollectionsButton({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Public collections',
      icon: const Icon(Icons.public),
      onPressed: () => context.router.push(const PublicCollectionsRoute()),
    );
  }
}
