import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
// ignore: depend_on_referenced_packages, it comes with path_provider.
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:score/features/playback/background_sound_fetcher.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/storage/kept_sounds_io.dart';

import 'test_sounds.dart';

class _Paths(final String support) extends PathProviderPlatform {
  @override
  Future<String?> getApplicationSupportPath() async => support;
}

/// Android's side of the plugin, as far as this app uses it.
class _Android(final Directory support, final TestSoundsServer server) {
  static const _downloader = MethodChannel(
    'com.bbflight.background_downloader',
  );

  /// How downloads ended while the app was closed, by the id of their task.
  final Map<String, String> endedWhileClosed = {};
  final List<String> enqueued = [];

  /// How often the server refuses the sign-in.
  int refusals = 0;

  TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Directory get arrivals => Directory(p.join(support.path, 'sounds_arriving'));

  void install() {
    PathProviderPlatform.instance = _Paths(support.path);
    _messenger
      ..setMockMethodCallHandler(_downloader, _answer)
      ..setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'),
        (call) async => ['wifi'],
      );
  }

  Future<Object?> _answer(MethodCall call) async {
    switch (call.method) {
      case 'permissionStatus':
        return PermissionStatus.granted.index;
      case 'popStatusUpdates':
        final ended = jsonEncode(endedWhileClosed);
        endedWhileClosed.clear();
        return ended;
      case 'popProgressUpdates':
        return '{}';
      case 'allTasks':
        return <Object?>[];
      case 'enqueueAll':
        final tasks =
            jsonDecode((call.arguments as List).first as String) as List;
        for (final task in tasks.cast<Map<String, Object?>>()) {
          enqueued.add(Uri.parse(task['url']! as String).pathSegments.last);
          Timer.run(() => unawaited(_download(task)));
        }
        return [for (final _ in tasks) true];
      case _:
        return null;
    }
  }

  Future<void> _download(Map<String, Object?> task) async {
    if (refusals > 0) {
      refusals--;
      return await _tell(task, [
        TaskStatus.failed.index,
        'TaskHttpException',
        'not signed in',
        401,
        null,
      ]);
    }
    final name = Uri.parse(task['url']! as String).pathSegments.last;
    await File(
      p.join(arrivals.path, task['filename']! as String),
    ).writeAsBytes(server.files[name]!.$2);
    await _tell(task, [
      TaskStatus.complete.index,
      null,
      <String, String>{},
      200,
      null,
      null,
    ]);
  }

  Future<void> _tell(Map<String, Object?> task, List<Object?> status) =>
      _messenger.handlePlatformMessage(
        'com.bbflight.background_downloader.background',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('statusUpdate', [jsonEncode(task), ...status]),
        ),
        (_) {},
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestSoundsServer server;
  late _Android android;
  late FileKeptSounds kept;
  late BackgroundSoundFetcher fetcher;
  late List<Sound> sounds;

  setUp(() async {
    final support = await Directory.systemTemp.createTemp('fetcher');
    addTearDown(() => support.delete(recursive: true));
    server = TestSoundsServer();
    for (var i = 0; i < 20; i++) {
      server.put('sound$i', recordings: '$i');
    }
    sounds = [
      for (final MapEntry(key: name, value: (_, file)) in server.files.entries)
        soundOf(name, file),
    ];
    android = _Android(support, server)..install();
    await android.arrivals.create();
    kept = FileKeptSounds(
      directory: await Directory(p.join(support.path, 'sounds')).create(),
    );
    fetcher = BackgroundSoundFetcher(
      clientFactory: server.api.clientFactory,
      kept: kept,
    );
    // The plugin is one for the whole app, and hands out what it missed once.
    FileDownloader().downloaderForTesting.retrievedLocallyStoredData = false;
  });

  Future<void> endWhileClosed(Sound sound, {required bool hasArrived}) async {
    final task = DownloadTask(
      url: 'https://api.test/sounds/${sound.name}',
      filename: keptSoundFileName(sound.name, sound.digest),
      directory: 'sounds_arriving',
      baseDirectory: BaseDirectory.applicationSupport,
      group: 'sounds',
    );
    if (hasArrived) {
      await File(
        p.join(android.arrivals.path, task.filename),
      ).writeAsBytes(server.files[sound.name]!.$2);
    }
    android.endedWhileClosed[task.taskId] = jsonEncode({
      'task': task.toJson(),
      'taskStatus': hasArrived
          ? TaskStatus.complete.index
          : TaskStatus.failed.index,
      if (!hasArrived)
        'exception': {
          'type': 'TaskConnectionException',
          'httpResponseCode': -1,
          'description': 'no network',
        },
    });
  }

  test('what arrived while the app was closed is not fetched again', () async {
    for (final sound in sounds) {
      await endWhileClosed(sound, hasArrived: true);
    }
    final told = <Sound>[];
    await fetcher.fetch(sounds, onKept: told.add);

    expect(await kept.list(), hasLength(20));
    expect(told, unorderedEquals(sounds));
    expect(android.enqueued, isEmpty);
  });

  test('what failed while the app was closed is tried again', () async {
    for (final sound in sounds) {
      await endWhileClosed(sound, hasArrived: false);
    }
    await fetcher.fetch(sounds, onKept: (_) {});

    expect(await kept.list(), hasLength(20));
  });

  test('every instrument is sent again when the sign-in ran out', () async {
    android.refusals = 20;
    await fetcher.fetch(sounds, onKept: (_) {});

    expect(await kept.list(), hasLength(20));
    expect(android.enqueued, hasLength(40));
  });

  test('what arrived is kept without asking the server', () async {
    await endWhileClosed(sounds.first, hasArrived: true);
    await fetcher.keepArrived();

    expect((await kept.list()).single.name, sounds.first.name);
    expect(await android.arrivals.list().toList(), isEmpty);
  });

  test('what arrived does not take the place of what is here', () async {
    final newer = soundFile(recordings: 'newer');
    await kept.write(
      soundOf(sounds.first.name, newer, digest: 'two'),
      newer,
    );
    await endWhileClosed(sounds.first, hasArrived: true);
    await fetcher.keepArrived();

    expect((await kept.list()).single.digest, 'two');
  });
}
