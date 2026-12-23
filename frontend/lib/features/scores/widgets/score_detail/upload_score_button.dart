import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_file.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/behaviours/upload_score.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/widgets/score_detail/replacement_review_page.dart';
import 'package:score/widgets/exceptions.dart';

/// Replacing the file of a score that is already there. Uploading new scores,
/// one or a book of them, is the upload page's (NewScorePage).
///
/// The picked file is shown before it replaces anything
/// ([ReplacementReviewPage]), the way new files are before they are uploaded,
/// and more so: this one overwrites what everybody reads, and what the score
/// is listed as along with it.
class const UploadScoreButton({
  super.key,
  required final Score score,
}) extends StatelessWidget {
  Future<void> uploadScore(BuildContext context) async {
    final pickResult = await GetIt.I<PickMusicXmlFile>()();
    if (!context.mounted) {
      return;
    }

    late final String musicxml;
    switch (pickResult) {
      case Failed(reason: final exception):
        // TODO proper message
        await showExceptionDialog(
          context,
          title: 'failed to pick musicxml file',
          message: exception.toString(),
        );
        return;
      case Success(:final value):
        if (value == null) {
          return;
        }
        musicxml = value;
    }

    // The document that was looked at is the one that is sent: it was read
    // once, for both.
    if (!context.mounted) {
      return;
    }
    final replace = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) =>
            ReplacementReviewPage(current: score, musicXml: musicxml),
      ),
    );
    if (replace != true || !context.mounted) {
      return;
    }

    final uploadResult = await GetIt.I<UploadScore>()((score.id, musicxml));
    if (!context.mounted) {
      return;
    }

    switch (uploadResult) {
      case Failed(reason: final exception):
        // TODO proper message
        await showExceptionDialog(
          context,
          title: 'failed to upload musicxml file',
          message: exception.toString(),
        );
        return;
      case Success():
        unawaited(Future(() => GetIt.I<SyncScores>()()));
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.upload_file),
      label: const Text('Replace this score'),
      onPressed: () => uploadScore(context),
    );
  }
}
