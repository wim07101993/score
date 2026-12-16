import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/score_details.dart';
import 'package:score/features/scores/widgets/score_preview.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

/// The file that is to replace [current], shown before it does: drawn, and
/// with every line the library lists the score by that it changes.
///
/// Replacing is the one upload that loses something. The document everybody
/// reads is overwritten, and so is everything listed about the score except its
/// tags, since that is read out of the new file — a title or a composer that
/// was corrected in the app comes back the way the file has it. So the page
/// pops with `true` only when the player says to replace, having seen both.
///
/// A file that is not a score says so and offers nothing to press but going
/// back: the server would refuse it. A score that cannot be drawn says so and
/// can still replace the old one, as uploading one can; it is the player's
/// call, with the reason in front of them.
///
/// Leaving does not ask first, the way leaving the review of new files does:
/// what is in front of the player is one file picked a moment ago, and going
/// back is how they say no to it.
class const ReplacementReviewPage({
  super.key,
  required final Score current,
  required final String musicXml,
}) extends StatefulWidget {
  @override
  State<ReplacementReviewPage> createState() => _ReplacementReviewPageState();
}

class _ReplacementReviewPageState() extends State<ReplacementReviewPage> {
  /// What the score will be listed as, read the way the server reads it; `null`
  /// when the file is not a score.
  late final Score? _listing = readScoreDetails(
    scoreId: widget.current.id,
    musicXml: widget.musicXml,
    lastChangedAt: DateTime.now().toUtc(),
  );

  ScoreController? _drawing;
  Object? _cannotBeDrawn;

  @override
  void initState() {
    super.initState();
    if (_listing != null) {
      try {
        _drawing = ScoreController(score: parseMusicXml(widget.musicXml));
      } catch (error) {
        _cannotBeDrawn = error;
      }
    }
  }

  @override
  void dispose() {
    _drawing?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listing = _listing;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Replace “${widget.current.title}”',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: listing == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'This file is not a MusicXML score, so it cannot replace '
                  'this one.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            )
          : ScorePreview(
              listing: listing,
              before: widget.current,
              fileName: null,
              drawing: _drawing,
              cannotBeDrawn: _cannotBeDrawn,
            ),
      bottomNavigationBar: SafeArea(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: theme.dividerColor)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (listing != null)
                  Expanded(
                    child: Text(
                      'Its tags stay as they are.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                if (listing != null) ...[
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    icon: const Icon(Icons.cloud_upload_outlined),
                    label: const Text('Replace'),
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
