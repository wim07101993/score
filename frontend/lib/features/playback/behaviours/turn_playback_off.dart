import 'package:behaviour/behaviour.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';

/// Takes the instruments off this device; scores are only read from then on.
class TurnPlaybackOff({
  super.monitor,
  required final SettingsStore store,
  required final SoundsDownload download,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'turn playback off';

  @override
  Future<void> action(BehaviourTrack? track) async {
    await store.write(playbackKey, playbackToStore(false));
    await download.removeAll();
  }
}
