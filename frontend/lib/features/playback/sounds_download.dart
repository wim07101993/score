import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/sound_fetcher.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/storage/sounds_api.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/features/settings/storage/settings_store.dart';

enum SoundsActivity() {
  idle,

  /// Asking the server which instruments it has.
  looking,

  downloading,

  /// The user stopped the download; it goes on when they say so.
  stopped,

  failed,
}

/// The instruments there are, the ones that are here, and what is going on to
/// get from the one to the other.
class const SoundsStatus({
  /// What the server has, or nothing while that is not known.
  final List<Sound>? offered,
  final List<KeptSound> kept = const [],
  final SoundsActivity activity = SoundsActivity.idle,

  /// Why the [activity] failed.
  final Object? failure,

  /// What the download that is going on, or went on last, is for.
  final List<Sound> wanted = const [],
}) {
  /// The instruments that are not here at all.
  List<Sound> get missing => [
    for (final sound in offered ?? const <Sound>[])
      if (!kept.any((kept) => kept.name == sound.name)) sound,
  ];

  /// The instruments the server has other recordings of.
  List<Sound> get changed => [
    for (final sound in offered ?? const <Sound>[])
      if (kept.any(
        (kept) => kept.name == sound.name && kept.digest != sound.digest,
      ))
        sound,
  ];

  int get arrived => wanted.where(_isKept).length;

  /// How much of the download is done, from 0 to 1.
  double get progress {
    final all = wanted.fold(0, (sum, sound) => sum + sound.size);
    final here = wanted
        .where(_isKept)
        .fold(0, (sum, sound) => sum + sound.size);
    return all == 0 ? 0 : here / all;
  }

  bool _isKept(Sound sound) => kept.any(
    (kept) => kept.name == sound.name && kept.digest == sound.digest,
  );

  SoundsStatus copyWith({
    List<Sound>? offered,
    List<KeptSound>? kept,
    SoundsActivity? activity,
    List<Sound>? wanted,
    Object? failure,
  }) => SoundsStatus(
    offered: offered ?? this.offered,
    kept: kept ?? this.kept,
    activity: activity ?? this.activity,
    wanted: wanted ?? this.wanted,
    failure: failure,
  );
}

/// Sees to it that the instruments are on this device while playback is on.
class SoundsDownload({
  required final SoundsApi api,
  required final KeptSounds kept,
  required final SoundFetcher fetcher,
  required final SettingsNotifier settings,
  required final SettingsStore store,
  required final AuthNotifier userInfo,
  required final Logger logger,
}) extends ValueNotifier<SoundsStatus> {
  this : super(const SoundsStatus()) {
    userInfo.addListener(resume);
  }

  static const stoppedKey = 'sounds_download_stopped';

  Future<void>? _looking;

  /// Shows what is here. When the disk cannot be read, that is still what was
  /// here before.
  Future<void> _refreshKept() async {
    try {
      final here = await kept.list();
      value = value.copyWith(kept: here, failure: value.failure);
    } on Exception catch (error, stackTrace) {
      logger.warning(
        'the instruments on this device could not be listed',
        error,
        stackTrace,
      );
    }
  }

  /// Asks what the server has. Whoever asks in the meantime waits for the same
  /// answer.
  Future<void> look() async {
    if (value.activity == SoundsActivity.downloading) return;
    await (_looking ??= _askServer().whenComplete(() => _looking = null));
  }

  Future<void> _askServer() async {
    final before = value.activity;
    value = value.copyWith(activity: SoundsActivity.looking);
    try {
      // Before the server is asked, as they can be played without it.
      if (settings.value.playback) await fetcher.keepArrived();
      value = value.copyWith(kept: await kept.list());
      final offered = await api.list();
      final stopped = await store.read(stoppedKey) != null;
      value = value.copyWith(
        offered: offered,
        activity: stopped && settings.value.playback
            ? SoundsActivity.stopped
            : SoundsActivity.idle,
      );
    } on Exception catch (error, stackTrace) {
      logger.info(
        'the server could not be asked for its instruments',
        error,
        stackTrace,
      );
      value = value.copyWith(
        activity: before == SoundsActivity.stopped
            ? before
            : SoundsActivity.failed,
        failure: error,
      );
    }
  }

  /// Fetches the instruments that are not here yet, as after a start of the
  /// app that was closed halfway. Instruments that changed are left as they
  /// are: fetching those is for the user to say.
  Future<void> resume() async {
    if (!settings.value.playback || userInfo.value == null) {
      return;
    }
    await look();
    if (value.activity == SoundsActivity.idle && value.missing.isNotEmpty) {
      await _download(value.missing);
    }
  }

  /// Goes on with a download that failed for a reason that may have passed.
  Future<void> tryAgain() async {
    if (value.activity == SoundsActivity.failed &&
        value.failure is! NoRoomForSoundsException) {
      await resume();
    }
  }

  /// Fetches everything that is not here or that changed.
  Future<void> download() async {
    await store.write(stoppedKey, null);
    await look();
    // It may have been looking since before the user asked to go on.
    if (value.activity == SoundsActivity.idle ||
        value.activity == SoundsActivity.stopped) {
      await _download([...value.missing, ...value.changed]);
    }
  }

  Future<void> _download(List<Sound> wanted) async {
    // Turned off while the server was asked.
    if (!settings.value.playback) return;
    value = value.copyWith(
      activity: SoundsActivity.downloading,
      wanted: wanted,
    );
    try {
      await fetcher.fetch(wanted, onKept: (_) => unawaited(_refreshKept()));
      await _refreshKept();
      value = value.copyWith(activity: SoundsActivity.idle);
    } on SoundsCancelledException {
      final isOn = settings.value.playback;
      if (isOn) {
        await store.write(stoppedKey, 'true');
      }
      await _refreshKept();
      value = value.copyWith(
        activity: isOn ? SoundsActivity.stopped : SoundsActivity.idle,
      );
    } catch (error, stackTrace) {
      logger.warning(
        'not all instruments could be fetched',
        error,
        stackTrace,
      );
      await _refreshKept();
      value = value.copyWith(
        activity: SoundsActivity.failed,
        failure: error,
      );
    }
  }

  Future<void> cancel() => fetcher.cancel();

  /// Takes every instrument off this device.
  Future<void> removeAll() async {
    if (value.activity == SoundsActivity.downloading) {
      final stopped = Completer<void>();
      void check() {
        if (value.activity != SoundsActivity.downloading &&
            !stopped.isCompleted) {
          stopped.complete();
        }
      }

      addListener(check);
      await fetcher.cancel();
      check();
      await stopped.future;
      removeListener(check);
    } else {
      // The system may still be at it from before the app was closed.
      await fetcher.cancel();
    }
    for (final sound in await kept.list()) {
      await kept.remove(sound);
    }
    await store.write(stoppedKey, null);
    value = SoundsStatus(offered: value.offered);
  }

  @override
  void dispose() {
    userInfo.removeListener(resume);
    super.dispose();
  }
}
