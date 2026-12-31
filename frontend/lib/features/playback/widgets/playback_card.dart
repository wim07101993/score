import 'package:material_ui/material_ui.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/storage/api_exception.dart';

class const PlaybackCard({
  super.key,
  required final bool isOn,
  required final bool isSignedIn,
  required final SoundsStatus status,
  required final VoidCallback onTurnedOn,
  required final VoidCallback onTurnedOff,
  required final VoidCallback onDownload,
  required final VoidCallback onCancel,
  required final VoidCallback onLook,
}) extends StatelessWidget {
  String get _explanation {
    if (isOn) {
      return switch (status.activity) {
        SoundsActivity.downloading =>
          'The instruments are coming in: ${status.arrived} of'
              ' ${status.wanted.length} are here. You can go on using the app.',
        SoundsActivity.stopped => 'The download of the instruments is stopped.',
        SoundsActivity.failed when status.failure is NoRoomForSoundsException =>
          'There is not enough room on this device for all instruments.',
        SoundsActivity.failed when _isUnreachable && status.kept.isNotEmpty =>
          'The server could not be reached. The instruments that are on this'
              ' device can be played.',
        SoundsActivity.failed when _isUnreachable =>
          'The server could not be reached.',
        SoundsActivity.failed => 'Not all instruments came in.',
        _ when status.missing.isNotEmpty => 'Not all instruments are here.',
        _ when status.changed.isNotEmpty =>
          'There are better recordings of some instruments,'
              ' ${_megabytes(status.changed.map((sound) => sound.size))}.',
        _ =>
          'Scores can be played with the sound of real instruments. They take'
              ' ${_megabytes(status.kept.map((sound) => sound.size))} on this'
              ' device.',
      };
    }
    const offer = 'Play scores with the sound of real instruments.';
    if (!isSignedIn) {
      return '$offer Sign in to turn this on.';
    }
    return switch (status) {
      SoundsStatus(offered: []) =>
        '$offer This server has no instruments to play them with.',
      SoundsStatus(:final offered?) =>
        '$offer Turning this on downloads'
            ' ${_megabytes(offered.map((sound) => sound.size))} to this device.',
      SoundsStatus(activity: SoundsActivity.failed) =>
        '$offer The server could not be asked which instruments it has.',
      _ => offer,
    };
  }

  bool get _isUnreachable => switch (status.failure) {
    ApiException(:final statusCode) => statusCode == null,
    _ => false,
  };

  (String, VoidCallback)? get _action {
    if (!isOn) {
      return isSignedIn && status.activity == SoundsActivity.failed
          ? ('Try again', onLook)
          : null;
    }
    return switch (status.activity) {
      SoundsActivity.downloading => ('Cancel', onCancel),
      SoundsActivity.looking => null,
      SoundsActivity.stopped => ('Go on', onDownload),
      SoundsActivity.failed => ('Try again', onDownload),
      SoundsActivity.idle
          when status.missing.isNotEmpty || status.changed.isNotEmpty =>
        ('Download', onDownload),
      SoundsActivity.idle => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final action = _action;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.play_circle_outline),
            title: const Text('Playback'),
            subtitle: Text(_explanation),
            value: isOn,
            onChanged:
                isOn ||
                    isSignedIn && (status.offered ?? const <Sound>[]).isNotEmpty
                ? (isOn) => isOn ? onTurnedOn() : onTurnedOff()
                : null,
          ),
          if (isOn && status.activity == SoundsActivity.downloading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LinearProgressIndicator(value: status.progress),
            ),
          if (action case (final label, final onPressed))
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: TextButton(onPressed: onPressed, child: Text(label)),
              ),
            ),
        ],
      ),
    );
  }
}

String _megabytes(Iterable<int> sizes) =>
    '${(sizes.fold(0, (sum, size) => sum + size) / 1e6).ceil()} MB';
