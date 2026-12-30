import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/playback/behaviours/turn_playback_off.dart';
import 'package:score/features/playback/behaviours/turn_playback_on.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/playback/widgets/playback_card.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/widgets/error_snack_bar.dart';

class const PlaybackSetting({
  super.key,
}) extends StatefulWidget {
  @override
  State<PlaybackSetting> createState() => _PlaybackSettingState();
}

class _PlaybackSettingState() extends State<PlaybackSetting> {
  final _settings = GetIt.I<SettingsNotifier>();
  final _download = GetIt.I<SoundsDownload>();
  final _userInfo = GetIt.I<AuthNotifier>();

  @override
  void initState() {
    super.initState();
    _look();
    _userInfo.addListener(_look);
  }

  @override
  void dispose() {
    _userInfo.removeListener(_look);
    super.dispose();
  }

  void _look() {
    if (_userInfo.value != null) unawaited(_download.look());
  }

  Future<void> _turnOff() async {
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Turn playback off?'),
        content: const Text(
          'The instruments are taken off this device. Turning playback on'
          ' again downloads them again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Turn off'),
          ),
        ],
      ),
    );
    if (isSure ?? false) {
      _tellWhenFailed(await GetIt.I<TurnPlaybackOff>()());
    }
  }

  Future<void> _turnOn() async =>
      _tellWhenFailed(await GetIt.I<TurnPlaybackOn>()());

  void _tellWhenFailed(ExceptionOr<void> result) {
    if (result case Failed(:final reason) when mounted) {
      ScaffoldMessenger.of(context).showSnackBar(errorSnackBar('$reason'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_settings, _download, _userInfo]),
      builder: (context, _) => PlaybackCard(
        isOn: _settings.value.playback,
        isSignedIn: _userInfo.value != null,
        status: _download.value,
        onTurnedOn: _turnOn,
        onTurnedOff: _turnOff,
        onDownload: _download.download,
        onCancel: _download.cancel,
        onLook: _download.look,
      ),
    );
  }
}
