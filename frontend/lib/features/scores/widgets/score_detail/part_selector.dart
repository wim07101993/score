import 'package:material_ui/material_ui.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

class const PartSelector({
  super.key,
  required final ScoreController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isLastVisible = controller.visibleParts.length <= 1;
        return Wrap(
          spacing: 8,
          runSpacing: 4,
          children: controller.score.parts
              .map(
                (part) {
                  final isVisible = controller.isPartVisible(part);
                  return FilterChip(
                    label: Text(part.name),
                    selected: isVisible,
                    onSelected: isVisible && isLastVisible
                        ? null
                        : (visible) => controller.setPartVisible(part, visible),
                  );
                },
              )
              .toList(growable: false),
        );
      },
    );
  }
}
