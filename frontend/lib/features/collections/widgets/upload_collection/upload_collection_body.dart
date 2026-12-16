import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/behaviours/exception_or.dart';
import 'package:score/features/collections/behaviours/save_collection.dart';
import 'package:score/features/collections/behaviours/save_collection_entry.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/suggested_collection_title.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/behaviours/upload_score.dart';
import 'package:score/features/scores/score_uploads.dart';
import 'package:score/features/scores/widgets/score_upload_list.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/widgets/exceptions.dart';
import 'package:score/widgets/unsaved_changes_guard.dart';

/// Uploading a book: many files, each made a score, all of them kept together
/// in a new collection.
///
/// The collection is made first, under the title the player gives it once the
/// files are picked, and every file goes in as soon as it is up. Made first,
/// because it is the one write everything else depends on: a server that
/// cannot be reached turns it down before a single file is sent, rather than
/// two hundred times over, and nothing is left behind. Filled as the files go
/// up, because a file that failed and is sent again later goes in the same way,
/// and the collection is always exactly the files that made it.
///
/// Each file is uploaded the way a single score always is, [UploadScore], and
/// put in the collection the way a score is added to one by hand,
/// [SaveCollectionEntry].
class const UploadCollectionBody({
  super.key,
  required final void Function(String collectionId) onFinished,
}) extends StatefulWidget {
  @override
  State<UploadCollectionBody> createState() => _UploadCollectionBodyState();
}

class _UploadCollectionBodyState() extends State<UploadCollectionBody> {
  late final _uploads = ScoreUploads(upload: _uploadIntoTheCollection);
  bool _wasBusy = false;

  Collection? _collection;
  bool _creating = false;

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

  Future<void> _uploadIntoTheCollection(
    String scoreId,
    String musicXml,
  ) async {
    (await GetIt.I<UploadScore>()((scoreId, musicXml))).orThrow();
    final added = await GetIt.I<SaveCollectionEntry>()(
      SaveCollectionEntryParams(
        collectionId: _collection!.id,
        scoreId: scoreId,
      ),
    );
    // Being told the score is in the collection already is being told what
    // was asked for: it is a file sent again after a first try that put it in
    // but whose answer never came back.
    if (added
        case Failed(
          :final reason,
        )
        when reason is! ScoreAlreadyInCollectionException) {
      throw reason;
    }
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
    unawaited(Future(() => GetIt.I<SyncScores>()()));
    if (_uploads.failed.isEmpty) {
      widget.onFinished(_collection!.id);
    }
  }

  Future<void> _pick() async {
    final picked = await GetIt.I<PickMusicXmlFiles>()();
    if (!mounted) {
      return;
    }
    final List<PickedMusicXmlFile> files;
    switch (picked) {
      case Failed(:final reason):
        await showExceptionDialog(
          context,
          title: 'Failed to pick the files',
          message: reason.toString(),
        );
        return;
      case Success(:final value):
        if (value.isEmpty) {
          return;
        }
        files = value;
    }
    if (!mounted) {
      return;
    }

    final title = await showDialog<String>(
      context: context,
      builder: (context) => _NameTheCollectionDialog(
        suggested: suggestedCollectionTitle(files),
        files: files.length,
      ),
    );
    if (!mounted || title == null) {
      return;
    }

    setState(() => _creating = true);
    final created = await GetIt.I<SaveCollection>()(
      SaveCollectionParams(title: title),
    );
    if (!mounted) {
      return;
    }
    setState(() => _creating = false);
    switch (created) {
      case Failed(:final reason):
        await showExceptionDialog(
          context,
          title: 'Failed to create the collection',
          message: reason.toString(),
        );
      case Success(:final value):
        setState(() => _collection = value);
        unawaited(_uploads.add(files));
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
            'The files that are still waiting will not be uploaded or put in '
            'the collection. Those that are already in it stay.',
        stay: 'Keep uploading',
        child: _collection == null ? _empty() : _uploading(_collection!),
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
              'Choose the MusicXML files of a book. Each one is uploaded as a '
              'score, and all of them are kept together in a new collection.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (_creating)
              const CircularProgressIndicator()
            else
              OutlinedButton.icon(
                icon: const Icon(Icons.upload_file),
                label: const Text('Choose the scores'),
                onPressed: _pick,
              ),
          ],
        ),
      ),
    );
  }

  Widget _uploading(Collection collection) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                collection.displayTitle,
                style: theme.textTheme.titleLarge,
              ),
              if (!_uploads.isBusy) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  icon: const Icon(Icons.collections_bookmark_outlined),
                  label: const Text('Open the collection'),
                  onPressed: () => widget.onFinished(collection.id),
                ),
              ],
            ],
          ),
        ),
        Expanded(child: ScoreUploadList(uploads: _uploads)),
      ],
    );
  }
}

/// Asking what the collection is to be called, once the files are picked and
/// before anything is sent, so that there is something to suggest.
class const _NameTheCollectionDialog({
  required final String suggested,
  required final int files,
}) extends StatefulWidget {
  @override
  State<_NameTheCollectionDialog> createState() =>
      _NameTheCollectionDialogState();
}

class _NameTheCollectionDialogState() extends State<_NameTheCollectionDialog> {
  late final _title = TextEditingController(text: widget.suggested)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.suggested.length,
    );

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _upload() => Navigator.of(context).pop(_title.text.trim());

  @override
  Widget build(BuildContext context) {
    final files = widget.files;
    return AlertDialog(
      title: const Text('Name the collection'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            files == 1
                ? 'The file is uploaded as a score and put in a new collection '
                      'with this name.'
                : 'The $files files are uploaded as scores and kept together '
                      'in a new collection with this name.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Title'),
            onSubmitted: (_) => _upload(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _upload,
          child: const Text('Upload'),
        ),
      ],
    );
  }
}
