import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:score/features/playback/score_player.dart';
import 'package:score/features/playback/widgets/pause_button.dart';
import 'package:score/features/playback/widgets/play_button.dart';
import 'package:score/features/playback/widgets/stop_button.dart';
import 'package:score/widgets/error_snack_bar.dart';

/// Playing the score, and once it plays, pausing and stopping it.
class const PlaybackButtons({
  super.key,
  required final ScorePlayer player,
}) extends StatelessWidget {
  Future<void> _play(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await player.play();
    } on InstrumentsMissingException {
      messenger.showSnackBar(
        errorSnackBar(
          'Not every instrument of this score is on this device yet. '
          'How far the download is, is in the settings.',
        ),
      );
    } catch (error) {
      player.logger.warning('The score could not be played', error);
      messenger.showSnackBar(
        errorSnackBar('The score could not be played: $error'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: player,
      builder: (context, activity, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (activity.isUnderway)
            StopButton(onPressed: () => unawaited(player.stop())),
          if (activity == PlaybackActivity.playing)
            PauseButton(onPressed: player.pause)
          else
            PlayButton(
              isPreparing: activity == PlaybackActivity.preparing,
              onPressed: () => unawaited(_play(context)),
            ),
        ],
      ),
    );
  }
}
