import 'dart:io';

import 'package:score/features/playback/background_sound_fetcher.dart';
import 'package:score/features/playback/sound_fetcher.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/storage/kept_sounds_io.dart';
import 'package:score/features/playback/storage/sounds_api.dart';

SoundFetcher makeSoundFetcher(SoundsApi api, KeptSounds kept) =>
    Platform.isAndroid && kept is FileKeptSounds
    ? BackgroundSoundFetcher(clientFactory: api.clientFactory, kept: kept)
    : OpenAppSoundFetcher(api: api, kept: kept);
