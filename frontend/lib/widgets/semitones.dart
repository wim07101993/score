import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/widgets/semitone_down_button.dart';
import 'package:score/widgets/semitone_up_button.dart';

class const Semitones({
  super.key,
  required final String label,
  required final String tooltip,
  required final int value,
  required final bool enabled,
  required final void Function(int) onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 6),
          SemitoneDownButton(
            onPressed: enabled && value > ScoreViewSettings.minTransposition
                ? () => onChanged(value - 1)
                : null,
          ),
          SizedBox(
            width: 28,
            child: Text(
              '${value > 0 ? '+' : ''}$value',
              textAlign: TextAlign.center,
            ),
          ),
          SemitoneUpButton(
            onPressed: enabled && value < ScoreViewSettings.maxTransposition
                ? () => onChanged(value + 1)
                : null,
          ),
        ],
      ),
    );
  }
}
