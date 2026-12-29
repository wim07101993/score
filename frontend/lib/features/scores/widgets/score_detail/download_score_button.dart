import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/behaviours/download_engraved_score.dart';
import 'package:score/features/scores/behaviours/download_score.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/widgets/exceptions.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart';

class const DownloadScoreButton({
  super.key,
  required final Score metadata,
  required final String musicxml,
  required final ScoreController controller,
}) extends StatelessWidget {
  Future<void> download(
    BuildContext context,
    DownloadScoreParams params,
  ) async {
    final result = await GetIt.I<DownloadScore>()(params);
    if (context.mounted) {
      await showFailure(context, result);
    }
  }

  Future<void> downloadEngraved(
    BuildContext context,
    EngravedScoreFormat format,
  ) async {
    final result = await GetIt.I<DownloadEngravedScore>()(
      DownloadEngravedScoreParams(
        metadata: metadata,
        music: controller.score.withParts(controller.visibleParts),
        hideEmptyParts: controller.style.hideEmptyParts,
        layout: GetIt.I<SettingsNotifier>().value.sheetLayout,
        format: format,
      ),
    );
    if (context.mounted) {
      await showFailure(context, result);
    }
  }

  Future<void> showFailure(
    BuildContext context,
    ExceptionOr<void> result,
  ) async {
    switch (result) {
      case Success():
        return;
      case Failed<void>(reason: final exception):
        await showExceptionDialog(
          context,
          title: 'failed to download score',
          message: exception.toString(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      builder: (context, menu, _) => OutlinedButton.icon(
        icon: const Icon(Icons.download),
        label: const Text('Download'),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
      menuChildren: [
        DownloadButtonMenuItem(
          onPressed: () => downloadEngraved(context, EngravedScoreFormat.pdf),
          icon: Icons.picture_as_pdf_outlined,
          title: 'PDF, as on screen (.pdf)',
          subtitle:
              'To print or to read anywhere, on A4 pages. In the key you are'
              ' reading it in, without the parts you have hidden.',
        ),
        DownloadButtonMenuItem(
          onPressed: () => downloadEngraved(context, EngravedScoreFormat.png),
          icon: Icons.image_outlined,
          title: 'Image, as on screen (.png)',
          subtitle:
              'The whole score in one picture, in the key you are reading it'
              ' in, without the parts you have hidden. The music gets small in'
              ' it when the score is long: take the PDF then.',
        ),
        DownloadButtonMenuItem(
          onPressed: () => download(
            context,
            DownloadScoreParams(metadata: metadata, musicxml: musicxml),
          ),
          icon: Icons.description_outlined,
          title: 'Score file, as written (.musicxml)',
          subtitle:
              'The score itself, as it was uploaded. It opens in other'
              ' music software and can be uploaded here again.',
        ),
        DownloadButtonMenuItem(
          onPressed: () => download(
            context,
            DownloadScoreParams(
              metadata: metadata,
              musicxml: const MusicXmlWriter().write(
                controller.score.withParts(controller.visibleParts),
              ),
              nameSuffix: ' (as on screen)',
            ),
          ),
          icon: Icons.visibility_outlined,
          title: 'Score file, as on screen (.musicxml)',
          subtitle:
              'In the key you are reading it in, without the parts you'
              ' have hidden. Not the original: do not upload it over this'
              ' score.',
        ),
      ],
    );
  }
}

class const DownloadButtonMenuItem({
  required final IconData icon,
  required final String title,
  required final String subtitle,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MenuItemButton(
      onPressed: onPressed,
      leadingIcon: Icon(icon),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
