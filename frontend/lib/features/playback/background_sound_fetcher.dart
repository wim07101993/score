import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/sound_fetcher.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/storage/kept_sounds_io.dart';
import 'package:score/storage/clients.dart';

/// Fetches with a notification, and goes on when the app is left.
///
/// The system may stop the app while it does. What came in by then waits in a
/// folder of its own until [fetch] is asked for it again.
class BackgroundSoundFetcher({
  required final ApiClientFactory clientFactory,
  required final FileKeptSounds kept,
}) implements SoundFetcher {
  static const _group = 'sounds';
  static const _arrivals = 'sounds_arriving';

  final _downloader = FileDownloader();
  final _changes = StreamController<TaskStatusUpdate>.broadcast(sync: true);
  bool _isCancelled = false;

  @override
  final ValueNotifier<bool> isShownBySystem = ValueNotifier(false);

  late final Future<void> _started = _start();

  Future<void> _start() async {
    _downloader
      ..registerCallbacks(group: _group, taskStatusCallback: _changes.add)
      ..configureNotificationForGroup(
        _group,
        running: const TaskNotification(
          'Downloading the instruments',
          '{numFinished} of {numTotal}',
        ),
        complete: const TaskNotification(
          'The instruments are here',
          'Scores can be played.',
        ),
        error: const TaskNotification(
          'Not all instruments came in',
          'Open the app to try again.',
        ),
        progressBar: true,
        groupNotificationId: _group,
      );
    await _downloader.configure(
      androidConfig: (Config.holdingQueue, (3, null, null)),
    );
    await _downloader.start(
      doTrackTasks: false,
      markDownloadedComplete: false,
      doRescheduleKilledTasks: false,
    );
  }

  @override
  Future<void> askToShow() async {
    final permissions = _downloader.permissions;
    var status = await permissions.status(PermissionType.notifications);
    if (status != PermissionStatus.granted) {
      status = await permissions.request(PermissionType.notifications);
    }
    isShownBySystem.value = status == PermissionStatus.granted;
  }

  Future<Directory> _openArrivals() async {
    final support = await getApplicationSupportDirectory();
    return await Directory(
      p.join(support.path, _arrivals),
    ).create(recursive: true);
  }

  Future<Set<String>> _runningFileNames() async => {
    for (final task in await _downloader.allTasks(group: _group)) task.filename,
  };

  @override
  Future<void> keepArrived() async {
    await _started;
    final running = await _runningFileNames();
    final here = {for (final sound in await kept.list()) sound.name};
    await for (final entry in (await _openArrivals()).list()) {
      final fileName = p.basename(entry.path);
      if (entry is! File || running.contains(fileName)) continue;
      final arrived = keptSoundOfFile(fileName, await entry.length());
      // Other recordings of one that is here are for [fetch] to take in, which
      // knows which of the two the server has now.
      if (arrived != null && !here.contains(arrived.name)) {
        await kept.moveIn(arrived.name, arrived.digest, entry);
      }
    }
  }

  @override
  Future<void> fetch(
    List<Sound> sounds, {
    required void Function(Sound sound) onKept,
  }) async {
    _isCancelled = false;
    final permission = await _downloader.permissions.status(
      PermissionType.notifications,
    );
    isShownBySystem.value = permission == PermissionStatus.granted;

    final arrivals = await _openArrivals();

    final waiting = {
      for (final sound in sounds)
        keptSoundFileName(sound.name, sound.digest): sound,
    };
    final done = Completer<void>();
    final sentAgain = <String>{};
    Object? failure;

    Future<bool> takeIn(String fileName) async {
      final sound = waiting[fileName];
      final file = File(p.join(arrivals.path, fileName));
      if (sound == null || !await file.exists()) {
        return false;
      }
      if (await file.length() != sound.size) {
        await file.delete();
        return false;
      }
      await kept.moveIn(sound.name, sound.digest, file);
      waiting.remove(fileName);
      onKept(sound);
      return true;
    }

    Future<void> enqueue(Iterable<Sound> sounds) async {
      final token = await clientFactory.authToken();
      final accepted = await _downloader.enqueueAll([
        for (final sound in sounds)
          DownloadTask(
            url: clientFactory.config.path('sounds/${sound.name}').toString(),
            headers: {'Authorization': 'Bearer $token'},
            filename: keptSoundFileName(sound.name, sound.digest),
            directory: _arrivals,
            baseDirectory: BaseDirectory.applicationSupport,
            group: _group,
            retries: 3,
          ),
      ]);
      if (accepted.contains(false)) {
        throw StateError('the system did not take on every download');
      }
    }

    Future<void> onChanged(TaskStatusUpdate change) async {
      final fileName = change.task.filename;
      final sound = waiting[fileName];
      switch (change.status) {
        case TaskStatus.canceled:
          _isCancelled = true;
          waiting.clear();
        case TaskStatus.complete when sound != null:
          if (!await takeIn(fileName)) {
            waiting.remove(fileName);
            failure ??= SoundIncompleteException(sound.name);
          }
        case TaskStatus.failed || TaskStatus.notFound when sound != null:
          final exception = change.exception;
          // It waited for so long that the sign-in it was sent with ran out.
          if (exception
              case TaskHttpException(
                httpResponseCode: 401,
              )
              when sentAgain.add(fileName)) {
            await enqueue([sound]);
            return;
          }
          waiting.remove(fileName);
          failure ??= switch (exception) {
            TaskFileSystemException(:final description)
                when description.contains('ENOSPC') ||
                    description.contains('No space left') =>
              const NoRoomForSoundsException(),
            _ => exception ?? SoundIncompleteException(sound.name),
          };
        case _:
          return;
      }
      if (waiting.isEmpty && !done.isCompleted) {
        done.complete();
      }
    }

    // One at a time, in the order they came: two of them moving files at once
    // would each see the other's.
    var handled = Future<void>.value();
    var isStarted = false;
    final changes = _changes.stream.listen((change) {
      // How an earlier run of the app ended: what came in then is in the folder,
      // and what did not is asked for again.
      if (!isStarted) return;
      handled = handled.then((_) => onChanged(change)).catchError((
        Object error,
      ) {
        failure ??= error;
        if (!done.isCompleted) done.complete();
      });
    });

    try {
      await _started;
      isStarted = true;
      final running = await _runningFileNames();
      final missing = <Sound>[];
      await (handled = handled.then((_) async {
        for (final MapEntry(:key, :value) in waiting.entries.toList()) {
          if (!running.contains(key) && !await takeIn(key)) {
            missing.add(value);
          }
        }
      }));
      if (!_isCancelled && missing.isNotEmpty) {
        await enqueue(missing);
      }
      if ((waiting.isEmpty || _isCancelled) && !done.isCompleted) {
        done.complete();
      }
      await done.future;
    } finally {
      await changes.cancel();
    }
    if (_isCancelled) {
      await _downloader.cancelAll(group: _group);
      throw const SoundsCancelledException();
    }
    if (failure case final failure?) {
      throw failure;
    }
  }

  @override
  Future<void> cancel() async {
    _isCancelled = true;
    await _downloader.cancelAll(group: _group);
  }
}
