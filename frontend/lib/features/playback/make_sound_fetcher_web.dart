import 'package:score/features/playback/sound_fetcher.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/storage/sounds_api.dart';

SoundFetcher makeSoundFetcher(SoundsApi api, KeptSounds kept) =>
    OpenAppSoundFetcher(api: api, kept: kept);
