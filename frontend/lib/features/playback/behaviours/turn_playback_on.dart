import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:score/features/playback/persistent_storage.dart';
import 'package:score/features/playback/sound_fetcher.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';

/// Lets scores be played on this device, for which the instruments are fetched
/// while the app is used for other things.
class TurnPlaybackOn({
  super.monitor,
  required final SettingsStore store,
  required final SoundFetcher fetcher,
  required final SoundsDownload download,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'turn playback on';

  @override
  Future<void> action(BehaviourTrack? track) async {
    await store.write(playbackKey, playbackToStore(true));
    await askForPersistentStorage();
    await fetcher.askToShow();
    unawaited(download.download());
  }
}
