import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:http/http.dart' as http;
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/playback/behaviours/turn_playback_off.dart';
import 'package:score/features/playback/behaviours/turn_playback_on.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/sound_fetcher.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';

import '../../test_auth.dart';
import '../../test_stores.dart';
import 'test_sounds.dart';

class _FullDevice() extends InMemoryKeptSounds {
  @override
  Future<void> write(Sound sound, Uint8List content) async =>
      throw const NoRoomForSoundsException();
}

class _FailingDisk() extends InMemoryKeptSounds {
  bool isFailing = false;

  @override
  Future<void> write(Sound sound, Uint8List content) async {
    await super.write(sound, content);
    isFailing = true;
  }

  @override
  Future<List<KeptSound>> list() async =>
      isFailing ? throw const FileSystemException('gone') : await super.list();
}

void main() {
  late TestSoundsServer server;
  late KeptSounds kept;
  late Stores stores;
  late SettingsNotifier settings;
  late AuthNotifier userInfo;
  late OpenAppSoundFetcher fetcher;
  late SoundsDownload download;

  /// The app as it is after a start, with what was kept before.
  Future<void> start() async {
    settings = SettingsNotifier(store: stores.settings);
    await settings.ready;
    fetcher = OpenAppSoundFetcher(
      api: server.api,
      kept: kept,
      patience: Duration.zero,
    );
    download = SoundsDownload(
      api: server.api,
      kept: kept,
      fetcher: fetcher,
      settings: settings,
      store: stores.settings,
      userInfo: userInfo,
      logger: Logger.detached('test'),
    );
  }

  setUp(() async {
    server = TestSoundsServer()
      ..put('violin')
      ..put('flute')
      ..put('piano', recordings: 'a large one');
    kept = InMemoryKeptSounds();
    stores = await Stores.inMemory();
    userInfo = await signedIn();
    await start();
  });

  Future<void> until(SoundsActivity activity) async {
    for (var i = 0; i < 200; i++) {
      if (download.value.activity == activity) return;
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    fail('it is ${download.value.activity}, not $activity');
  }

  Future<Map<String, String>> here() async => {
    for (final sound in await kept.list()) sound.name: sound.digest,
  };

  Future<void> turnOn() async {
    await TurnPlaybackOn(
      store: stores.settings,
      fetcher: fetcher,
      download: download,
    )();
    await pumpEventQueue();
  }

  Future<void> turnOff() async {
    await TurnPlaybackOff(store: stores.settings, download: download)();
  }

  test('nothing is fetched while playback is off', () async {
    await download.resume();
    await download.look();

    expect(server.asked, isEmpty);
    expect(download.value.missing, hasLength(3));
  });

  test('turning it on brings every instrument here', () async {
    await turnOn();
    await until(SoundsActivity.idle);

    expect(await here(), {'violin': 'one', 'flute': 'one', 'piano': 'one'});
    expect(settings.value.playback, isTrue);
    expect(download.value.missing, isEmpty);
    expect(download.value.arrived, 3);
    expect(download.value.progress, 1);
  });

  test('a late look at the disk does not start it again', () async {
    await turnOn();
    await until(SoundsActivity.idle);
    await pumpEventQueue();

    expect(download.value.activity, SoundsActivity.idle);
  });

  test('a start after half of it fetches only the rest', () async {
    final file = soundFile(recordings: 'x');
    await kept.write(soundOf('violin', file), file);
    await stores.settings.write('playback', 'true');
    await start();

    await download.resume();

    expect(server.asked, unorderedEquals(['flute', 'piano']));
    expect(await here(), hasLength(3));
  });

  test('stopping it keeps what is here, also after a start', () async {
    final hold = Completer<void>();
    server.hold = hold.future;
    await turnOn();
    await until(SoundsActivity.downloading);
    await download.cancel();
    hold.complete();
    await until(SoundsActivity.stopped);
    server.asked.clear();

    await start();
    await download.resume();
    expect(download.value.activity, SoundsActivity.stopped);
    expect(server.asked, isEmpty);

    await download.download();
    expect(download.value.activity, SoundsActivity.idle);
    expect(await here(), hasLength(3));
  });

  test('changed recordings are offered, not fetched on their own', () async {
    await turnOn();
    await until(SoundsActivity.idle);
    server
      ..asked.clear()
      ..put('violin', digest: 'two')
      ..files.remove('flute');

    await download.resume();
    expect(server.asked, isEmpty);
    expect(download.value.changed.single.name, 'violin');

    await download.download();
    expect(server.asked, ['violin']);
    // What the server no longer has can still be played.
    expect(await here(), {'violin': 'two', 'flute': 'one', 'piano': 'one'});
    expect(download.value.changed, isEmpty);
  });

  test('turning it off takes everything off the device', () async {
    await turnOn();
    await until(SoundsActivity.idle);
    await turnOff();
    await pumpEventQueue();

    expect(await here(), isEmpty);
    expect(settings.value.playback, isFalse);
    expect(download.value.kept, isEmpty);
  });

  test('turning it off halfway leaves nothing behind', () async {
    final hold = Completer<void>();
    server.hold = hold.future;
    await turnOn();
    await until(SoundsActivity.downloading);
    final off = turnOff();
    hold.complete();
    await off;
    await pumpEventQueue();

    expect(await here(), isEmpty);
    expect(download.value.activity, SoundsActivity.idle);
  });

  test('a server that stumbles is asked again', () async {
    server.insteadOf['violin'] = [
      problem(500, 'internal_server_error'),
      http.Response.bytes(
        [1, 2],
        200,
        headers: {'content-type': 'application/octet-stream', 'etag': '"one"'},
      ),
    ];
    await turnOn();
    await until(SoundsActivity.idle);

    expect(await here(), hasLength(3));
    expect(server.asked.where((name) => name == 'violin'), hasLength(3));
  });

  test('one that cannot be had does not keep the others away', () async {
    server.insteadOf['violin'] = [problem(404, 'sound_not_found')];
    await turnOn();
    await until(SoundsActivity.failed);
    expect(await here(), hasLength(2));

    await download.tryAgain();
    expect(await here(), hasLength(3));
    expect(download.value.activity, SoundsActivity.idle);
  });

  test('without a network it says so, and what is here stays', () async {
    await turnOn();
    await until(SoundsActivity.idle);
    server.isReachable = false;
    await download.look();

    expect(download.value.activity, SoundsActivity.failed);
    expect(download.value.kept, hasLength(3));
  });

  test('a full device is not filled over and over', () async {
    kept = _FullDevice();
    await start();
    await turnOn();
    await until(SoundsActivity.failed);
    expect(download.value.failure, isA<NoRoomForSoundsException>());
    server.asked.clear();

    await download.tryAgain();
    expect(server.asked, isEmpty);
  });

  test('an instrument this version cannot play is not offered', () async {
    server.format = 2;
    await download.look();

    expect(download.value.offered, isEmpty);
  });

  test('turned off while the server is asked, nothing is fetched', () async {
    await stores.settings.write('playback', 'true');
    await start();
    final resumed = download.resume();
    await turnOff();
    await resumed;

    expect(server.asked, isEmpty);
    expect(await here(), isEmpty);
  });

  test('turned on while the server is asked, everything is fetched', () async {
    final looked = download.look();
    await turnOn();
    await looked;
    await until(SoundsActivity.idle);

    expect(await here(), hasLength(3));
  });

  test('a disk that fails does not leave it downloading for ever', () async {
    kept = _FailingDisk();
    await start();
    await turnOn();
    await until(SoundsActivity.idle);
    await download.look();

    expect(download.value.activity, SoundsActivity.failed);
  });
}
