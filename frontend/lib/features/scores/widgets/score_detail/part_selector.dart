import 'package:flutter/material.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

class const PartSelector({
  super.key,
  required final ScoreController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Wrap(
        spacing: 8,
        runSpacing: 4,
        children: controller.score.parts
            .map(
              (part) => FilterChip(
                label: Text(part.name),
                selected: controller.isPartVisible(part),
                onSelected: (visible) =>
                    controller.setPartVisible(part, visible),
              ),
            )
            .toList(growable: false),
      ),
    );
  }
}
