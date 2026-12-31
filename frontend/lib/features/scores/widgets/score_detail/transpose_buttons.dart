import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/capo.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/score_controller_extensions.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

class const TransposeButtons({
  super.key,
  required final ScoreController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final semitones = controller.transposition.chromaticSemitones;
        final capoFret = capoFretForTransposition(semitones);
        return Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Transpose'),
                if (capoFret != null)
                  Tooltip(
                    message:
                        'Where a capo goes to play the chords as they are'
                        ' written and sound in this key.',
                    child: Text(
                      'capo $capoFret',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            IconButton(
              tooltip: 'A semitone lower',
              icon: const Icon(Icons.remove),
              onPressed: semitones <= ScoreViewSettings.minTransposition
                  ? null
                  : () => controller.transposeTo(semitones - 1),
            ),
            SizedBox(
              width: 36,
              child: Text(
                '${semitones > 0 ? '+' : ''}$semitones',
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: 'A semitone higher',
              icon: const Icon(Icons.add),
              onPressed: semitones >= ScoreViewSettings.maxTransposition
                  ? null
                  : () => controller.transposeTo(semitones + 1),
            ),
          ],
        );
      },
    );
  }
}
