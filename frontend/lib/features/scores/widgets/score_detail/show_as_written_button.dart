import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/score_controller_extensions.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

class const ShowAsWrittenButton({
  super.key,
  required final ScoreController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TextButton(
        onPressed: () => controller
          ..transposeTo(0)
          ..showAllParts(),
        child: const Text('Show as written'),
      ),
    );
  }
}
