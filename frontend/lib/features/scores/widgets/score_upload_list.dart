import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/score_uploads.dart';

/// Every file of [uploads] and how far it got, under a line that says how far
/// all of them got.
///
/// A file that failed says why where it is, and can be sent again from there:
/// the reason is the thing to read before trying again, since a file that is
/// not a score will not become one by being sent twice, and a server that
/// could not be reached may well be reachable now.
class const ScoreUploadList({
  super.key,
  required final ScoreUploads uploads,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: uploads,
      builder: (context, _) {
        final all = uploads.uploads;
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: all.length + 1,
          itemBuilder: (context, index) => index == 0
              ? _Progress(uploads: uploads)
              : _Row(uploads: uploads, upload: all[index - 1]),
        );
      },
    );
  }
}

class const _Progress({
  required final ScoreUploads uploads,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = uploads.uploads.length;
    final uploaded = uploads.uploaded.length;
    final failed = uploads.failed.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              '$uploaded of $total uploaded',
              if (failed > 0) '$failed failed',
            ].join(', '),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: total == 0 ? 0 : (uploaded + failed) / total,
          ),
          if (failed > 1 && !uploads.isBusy) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: Text('Try the $failed failed files again'),
              onPressed: () => unawaited(uploads.retryFailed()),
            ),
          ],
        ],
      ),
    );
  }
}

class const _Row({
  required final ScoreUploads uploads,
  required final ScoreUpload upload,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final failure = upload.failure;

    return ListTile(
      leading: SizedBox.square(
        dimension: 24,
        child: switch (upload.state) {
          ScoreUploadState.waiting => Icon(
            Icons.schedule,
            color: theme.colorScheme.outline,
          ),
          ScoreUploadState.uploading => const Padding(
            padding: EdgeInsets.all(2),
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          ScoreUploadState.uploaded => Icon(
            Icons.check_circle,
            color: theme.colorScheme.primary,
          ),
          ScoreUploadState.failed => Icon(
            Icons.error,
            color: theme.colorScheme.error,
          ),
        },
      ),
      title: Text(upload.file.name),
      subtitle: switch (upload.state) {
        ScoreUploadState.waiting => const Text('Waiting'),
        ScoreUploadState.uploading => const Text('Uploading…'),
        ScoreUploadState.uploaded => const Text('Uploaded'),
        ScoreUploadState.failed => Text(
          // A file that is not a score is the failure a player can do
          // something about, and "FormatException:" in front of it says
          // nothing to them.
          failure is FormatException ? failure.message : '$failure',
          style: TextStyle(color: theme.colorScheme.error),
        ),
      },
      trailing: upload.state == ScoreUploadState.failed
          ? IconButton(
              tooltip: 'Try again',
              icon: const Icon(Icons.refresh),
              onPressed: () => unawaited(uploads.retry(upload)),
            )
          : null,
    );
  }
}
