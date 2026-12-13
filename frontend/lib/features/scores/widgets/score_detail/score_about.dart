import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/instruments.dart';
import 'package:score/features/scores/widgets/score_detail/download_score_button.dart';
import 'package:score/features/scores/widgets/score_detail/perform_button.dart';
import 'package:score/features/scores/widgets/score_detail/score_view_settings_editor.dart';
import 'package:score/features/scores/widgets/score_detail/upload_score_button.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

class const ScoreAbout({
  super.key,
  required final ScoreWithMusicxml score,
  required final ScoreController controller,
  required final VoidCallback? onPerform,
  final bool keptAsYourReading = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metadata = score.metadata;
    final creators = score.metadata.creators;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        PerformButton(onPressed: onPerform),
        const SizedBox(height: 16),
        if (creators.composers.isNotEmpty)
          _textProperty(theme, 'Composed by', creators.composers.join(', ')),
        if (creators.lyricists.isNotEmpty)
          _textProperty(theme, 'Lyrics by', creators.lyricists.join(', ')),
        if (metadata.work?.number?.isEmpty == false)
          _textProperty(theme, 'Work Number', metadata.work?.number ?? ''),
        if (metadata.work?.title?.isEmpty == false)
          _textProperty(theme, 'Work Title', metadata.work?.title ?? ''),
        if (metadata.movement?.number?.isEmpty == false)
          _textProperty(
            theme,
            'Movement Number',
            metadata.movement?.number ?? '',
          ),
        if (metadata.movement?.title?.isEmpty == false)
          _textProperty(
            theme,
            'Movement Title',
            metadata.movement?.title ?? '',
          ),
        if (metadata.instruments.isNotEmpty)
          _chipListProperty(
            theme,
            'Instruments',
            metadata.instruments.map(instrumentName).toList(growable: false),
          ),
        if (metadata.tags.isNotEmpty)
          _chipListProperty(theme, 'Tags', metadata.tags),
        const SizedBox(height: 10),
        Text('How you read it', style: theme.textTheme.titleMedium),
        ScoreViewSettingsEditor(
          controller: controller,
          keptAsYourReading: keptAsYourReading,
        ),
        const SizedBox(height: 10),
        Text('The score file', style: theme.textTheme.titleMedium),
        const SizedBox(height: 2),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              DownloadScoreButton(
                metadata: metadata,
                musicxml: score.musicxml,
                controller: controller,
              ),
              ValueListenableBuilder(
                valueListenable: GetIt.I<AuthNotifier>(),
                builder: (context, user, _) => user?.isScoreEditor == true
                    ? UploadScoreButton(scoreId: metadata.id)
                    : const SizedBox(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _textProperty(ThemeData theme, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    );
  }

  Widget _chipListProperty(
    ThemeData theme,
    String label,
    List<String> elements,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: elements
                .map(
                  (element) => Chip(
                    label: Text(element),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                )
                .toList(growable: false),
          ),
        ),
      ],
    );
  }
}
