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
import 'package:score/features/scores/upload_review.dart';
import 'package:score/features/scores/widgets/score_upload_list.dart';
import 'package:score/features/scores/widgets/upload_review_view.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/widgets/exceptions.dart';
import 'package:score/widgets/unsaved_changes_guard.dart';

/// Uploading a book: many files, each made a score, all of them kept together
/// in a new collection.
///
/// The files are looked at before anything is sent, the way uploading scores
/// is ([UploadReview], [UploadReviewView]), and the collection is named there
/// too, in a field above the files. That is where the name belongs: it is
/// suggested from the files' names ([suggestedCollectionTitle]), so it can
/// only be offered once they are picked, and it follows the files that are
/// added and left out for as long as the player has not typed one of their
/// own. It is also seen next to the button that makes the collection, rather
/// than asked for in a dialog in between, so that pressing it is the one
/// deliberate act it ought to be.
///
/// The collection is made first, when that button is pressed, and every file
/// goes in as soon as it is up. Made first, because it is the one write
/// everything else depends on: a server that cannot be reached turns it down
/// before a single file is sent, rather than two hundred times over, and
/// nothing is left behind — the files and the name stay as they were, to be
/// sent again. Filled as the files go up, because a file that failed and is
/// sent again later goes in the same way, and the collection is always exactly
/// the files that made it.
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
  final _review = UploadReview();
  late final _uploads = ScoreUploads(upload: _uploadIntoTheCollection);
  bool _wasBusy = false;

  final _title = TextEditingController();

  /// The title last suggested, which the field follows the files with for as
  /// long as it still says it.
  String _suggested = '';

  Collection? _collection;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _uploads.addListener(_onUploadsChanged);
    _review.addListener(_suggestTitle);
  }

  @override
  void dispose() {
    _review
      ..removeListener(_suggestTitle)
      ..dispose();
    _uploads
      ..removeListener(_onUploadsChanged)
      ..dispose();
    _title.dispose();
    super.dispose();
  }

  void _suggestTitle() {
    if (_collection != null || _title.text != _suggested) {
      return;
    }
    final suggested = suggestedCollectionTitle(
      _review.files.map((file) => file.file).toList(growable: false),
    );
    // The review says something changed every time a file is read; setting
    // the same text again would move the cursor of somebody about to type.
    if (suggested != _suggested) {
      _suggested = suggested;
      _title.text = suggested;
    }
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
    switch (picked) {
      case Failed(:final reason):
        await showExceptionDialog(
          context,
          title: 'Failed to pick the files',
          message: reason.toString(),
        );
      case Success(:final value):
        _review.add(value);
    }
  }

  Future<void> _submit() async {
    setState(() => _creating = true);
    final created = await GetIt.I<SaveCollection>()(
      SaveCollectionParams(title: _title.text.trim()),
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
        unawaited(_uploads.add(_review.submit()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_review, _uploads]),
      builder: (context, _) {
        final collection = _collection;
        return collection != null
            ? UnsavedChangesGuard(
                unsaved: _uploads.isBusy,
                title: 'Stop uploading?',
                message:
                    'The files that are still waiting will not be uploaded or '
                    'put in the collection. Those that are already in it stay.',
                stay: 'Keep uploading',
                child: _uploading(collection),
              )
            : UnsavedChangesGuard(
                unsaved: !_review.isEmpty,
                title: 'Leave without uploading?',
                message:
                    'None of the files you picked has been uploaded, and the '
                    'collection has not been made. Leaving forgets them.',
                stay: 'Keep reviewing',
                child: _review.isEmpty
                    ? _empty()
                    : UploadReviewView(
                        review: _review,
                        onAddFiles: _pick,
                        onSubmit: () => unawaited(_submit()),
                        submitting: _creating,
                        header: TextField(
                          controller: _title,
                          enabled: !_creating,
                          decoration: const InputDecoration(
                            labelText: 'Name of the collection',
                            helperText:
                                'The scores are kept together under this name.',
                          ),
                        ),
                      ),
              );
      },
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
              'Choose the MusicXML files of a book. Each one is shown before '
              'anything is sent, then uploaded as a score, and all of them are '
              'kept together in a new collection.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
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
