import 'package:get_it/get_it.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/observability/get_it.dart';
import 'package:score/features/playback/behaviours/turn_playback_off.dart';
import 'package:score/features/playback/behaviours/turn_playback_on.dart';
import 'package:score/features/playback/make_sound_fetcher_io.dart'
    if (dart.library.js_interop) 'package:score/features/playback/make_sound_fetcher_web.dart';
import 'package:score/features/playback/score_player.dart';
import 'package:score/features/playback/sound_fetcher.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/storage/sounds_api.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:score/storage/clients.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

extension PlaybackGetItExtensions on GetIt {
  void registerPlayback() {
    registerLazySingletonAsync(
      () async => SoundsApi(clientFactory: await getAsync<ApiClientFactory>()),
    );
    registerLazySingletonAsync<SoundFetcher>(
      () async => makeSoundFetcher(
        await getAsync<SoundsApi>(),
        await getAsync<KeptSounds>(),
      ),
    );
    registerLazySingletonAsync(
      () async => SoundsDownload(
        api: await getAsync<SoundsApi>(),
        kept: await getAsync<KeptSounds>(),
        fetcher: await getAsync<SoundFetcher>(),
        settings: await getAsync<SettingsNotifier>(),
        store: await getAsync<SettingsStore>(),
        userInfo: await getAsync<AuthNotifier>(),
        logger: logger('Playback'),
      ),
      dispose: (download) => download.dispose(),
    );
    registerFactoryParam<ScorePlayer, ScoreController, void>(
      (controller, _) => ScorePlayer(
        controller: controller,
        kept: get(),
        logger: logger('Playback'),
      ),
    );
    registerFactory(
      () => TurnPlaybackOn(
        monitor: get(),
        store: get(),
        fetcher: get(),
        download: get(),
      ),
    );
    registerFactory(
      () => TurnPlaybackOff(monitor: get(), store: get(), download: get()),
    );
  }
}
