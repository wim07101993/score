import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/behaviours/exception_or.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/behaviours/upload_score.dart';
import 'package:score/features/scores/score_uploads.dart';
import 'package:score/features/scores/widgets/score_upload_list.dart';
import 'package:score/widgets/exceptions.dart';
import 'package:score/widgets/unsaved_changes_guard.dart';

/// Uploading one score, or a whole book of them at once.
///
/// One file is what uploading always was: once it is up the player is taken to
/// it, which is where they were going to check it came out right. Many are a
/// list, each file with how far it got, and once every one of them is up the
/// player is taken to the scores, where the book now is. A file that fails
/// keeps the player here, with the reason next to it and a way to send it
/// again, since being taken away is the one way to never find out which of
/// two hundred files did not make it.
///
/// Each file is uploaded the way a single one always was, [UploadScore], so
/// one that is refused offline, or by a server that does not take it, is
/// refused the same way and says the same thing.
class const NewScoreBody({
  super.key,
  required final void Function(String scoreId) onUploadedOne,
  required final VoidCallback onFinished,
}) extends StatefulWidget {
  @override
  State<NewScoreBody> createState() => _NewScoreBodyState();
}

class _NewScoreBodyState() extends State<NewScoreBody> {
  final _uploads = ScoreUploads(
    upload: (scoreId, musicXml) async =>
        (await GetIt.I<UploadScore>()((scoreId, musicXml))).orThrow(),
  );
  bool _wasBusy = false;

  @override
  void initState() {
    super.initState();
    _uploads.addListener(_onUploadsChanged);
  }

  @override
  void dispose() {
    _uploads
      ..removeListener(_onUploadsChanged)
      ..dispose();
    super.dispose();
  }

  void _onUploadsChanged() {
    final busy = _uploads.isBusy;
    if (_wasBusy && !busy) {
      _settled();
    }
    _wasBusy = busy;
  }

  void _settled() {
    if (_uploads.uploaded.isEmpty) {
      return;
    }
    // Once for the lot rather than once a file: what a sync brings in is what
    // changed since the last one, and two hundred of them asking that at
    // once is two hundred times the same answer.
    unawaited(Future(() => GetIt.I<SyncScores>()()));
    if (_uploads.failed.isNotEmpty) {
      return;
    }
    final all = _uploads.uploads;
    if (all.length == 1) {
      widget.onUploadedOne(all.single.scoreId);
      return;
    }
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text('All ${all.length} scores are uploaded.')),
    );
    widget.onFinished();
  }

  Future<void> _pick() async {
    final picked = await GetIt.I<PickMusicXmlFiles>()();
    if (!mounted) {
      return;
    }
    switch (picked) {
      case Failed(:final reason):
        await showExceptionDialog(
          context,
          title: 'Failed to pick the files',
          message: reason.toString(),
        );
      case Success(:final value):
        unawaited(_uploads.add(value));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _uploads,
      builder: (context, _) => UnsavedChangesGuard(
        unsaved: _uploads.isBusy,
        title: 'Stop uploading?',
        message:
            'The files that are still waiting will not be uploaded. Those '
            'that are already uploaded stay.',
        stay: 'Keep uploading',
        child: _uploads.uploads.isEmpty ? _empty() : _uploading(),
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Choose a MusicXML file to upload, or many at once: a whole '
              'book of them.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            _UploadScoresButton(onPressed: _pick),
          ],
        ),
      ),
    );
  }

  Widget _uploading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _UploadScoresButton(onPressed: _pick),
              if (!_uploads.isBusy && _uploads.uploaded.isNotEmpty)
                FilledButton.icon(
                  icon: const Icon(Icons.library_music_outlined),
                  label: const Text('Go to the scores'),
                  onPressed: widget.onFinished,
                ),
            ],
          ),
        ),
        Expanded(child: ScoreUploadList(uploads: _uploads)),
      ],
    );
  }
}

class const _UploadScoresButton({
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.upload_file),
      label: const Text('Upload score(s)'),
      onPressed: onPressed,
    );
  }
}
