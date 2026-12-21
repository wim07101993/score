import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/links/widgets/share_score_button.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/instruments.dart';
import 'package:score/features/scores/widgets/score_detail/change_details_button.dart';
import 'package:score/features/scores/widgets/score_detail/delete_score_button.dart';
import 'package:score/features/scores/widgets/score_detail/download_score_button.dart';
import 'package:score/features/scores/widgets/score_detail/perform_button.dart';
import 'package:score/features/scores/widgets/score_detail/score_metadata_editor.dart';
import 'package:score/features/scores/widgets/score_detail/score_view_settings_editor.dart';
import 'package:score/features/scores/widgets/score_detail/upload_score_button.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

class const ScoreAbout({
  super.key,
  required final ScoreWithMusicxml score,
  required final ScoreController controller,
  required final VoidCallback? onPerform,
  final bool keptAsYourReading = false,

  /// Deleting the score, offered to editors when it is given. Only the page of
  /// the score itself gives it: a score opened out of a set or a collection is
  /// in one, and is not deleted while it is.
  final VoidCallback? onDelete,

  /// Whether the score is read through a link rather than out of the library.
  /// Whoever reads it that way was handed this one score, to read: nothing
  /// about the library is offered next to it, whoever they are, not correcting
  /// or replacing the score and not handing it on.
  final bool throughALink = false,
}) extends StatefulWidget {
  @override
  State<ScoreAbout> createState() => _ScoreAboutState();
}

class _ScoreAboutState() extends State<ScoreAbout> {
  final _auth = GetIt.I<AuthNotifier>();

  /// Whether what the score says about itself is being changed. Only an editor
  /// can, as only an editor can upload: it is the document everybody reads.
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onUserChanged);
  }

  @override
  void dispose() {
    _auth.removeListener(_onUserChanged);
    super.dispose();
  }

  void _onUserChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final score = widget.score;
    final metadata = score.metadata;
    final creators = score.metadata.creators;
    final mayEdit = !widget.throughALink && _auth.value?.isScoreEditor == true;
    final mayShare = !widget.throughALink && _auth.value?.isScoreViewer == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        PerformButton(onPressed: widget.onPerform),
        const SizedBox(height: 16),
        if (_editing && mayEdit)
          ScoreMetadataEditor(
            key: ValueKey(metadata.id),
            score: metadata,
            onDone: () => setState(() => _editing = false),
          )
        else ...[
          if (mayEdit)
            Align(
              alignment: Alignment.centerRight,
              child: ChangeDetailsButton(
                onPressed: () => setState(() => _editing = true),
              ),
            ),
          if (creators.composers.isNotEmpty)
            _textProperty(theme, 'Composed by', creators.composers.join(', ')),
          if (creators.lyricists.isNotEmpty)
            _textProperty(theme, 'Lyrics by', creators.lyricists.join(', ')),
          if (metadata.copyright.isNotEmpty)
            _textProperty(theme, 'Copyright', metadata.copyright),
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
        ],
        const SizedBox(height: 10),
        Text('How you read it', style: theme.textTheme.titleMedium),
        ScoreViewSettingsEditor(
          controller: widget.controller,
          keptAsYourReading: widget.keptAsYourReading,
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
                controller: widget.controller,
              ),
              if (mayShare) ShareScoreButton(score: metadata),
              if (mayEdit) UploadScoreButton(score: metadata),
              if (mayEdit && widget.onDelete != null)
                DeleteScoreButton(onPressed: widget.onDelete),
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
