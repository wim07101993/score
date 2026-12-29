import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/scores/upload_review.dart';
import 'package:score/features/scores/widgets/score_preview.dart';

/// The files of [review], each to be looked at before any of them is sent, and
/// the one button that sends them.
///
/// On a screen wide enough for both, the files are a list beside the one being
/// looked at, the way a mail program shows a folder: going through a book is
/// clicking down the list. On a phone there is room for one of the two, so the
/// list is a page of its own and each file opens over it, with the files
/// before and after it a button away; back is back to the list. A single file
/// on a phone is shown straight away, since a list of one is a tap for nothing.
///
/// The files are not sent from here: [onSubmit] is what the page does with
/// them, which for a book that becomes a collection is more than uploading.
/// [header] is what the page asks for besides the files, such as the name of
/// that collection, above the list where it is seen before the button is.
class const UploadReviewView({
  super.key,
  required final UploadReview review,
  required final VoidCallback onAddFiles,
  required final VoidCallback onSubmit,
  final Widget? header,

  /// Whether [onSubmit] is still at work, during which it is not offered again.
  final bool submitting = false,
}) extends StatefulWidget {
  /// The narrowest a screen is that shows the list and a score side by side:
  /// the list's own width, and a score that is still a page of music beside it.
  static const double wideFrom = 760;

  static const double listWidth = 340;

  @override
  State<UploadReviewView> createState() => _UploadReviewViewState();
}

class _UploadReviewViewState() extends State<UploadReviewView> {
  /// The file shown beside the list, on a wide screen.
  FileUnderReview? _lookingAt;

  UploadReview get _review => widget.review;

  void _drop(FileUnderReview file) {
    final files = _review.files;
    final index = files.indexOf(file);
    _review.drop(file);
    if (file == _lookingAt) {
      final left = _review.files;
      setState(
        () => _lookingAt = left.isEmpty
            ? null
            : left[math.min(index, left.length - 1)],
      );
    }
  }

  Future<void> _open(FileUnderReview file) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _FilePage(review: _review, first: file),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _review,
      builder: (context, _) {
        final files = _review.files;
        return LayoutBuilder(
          builder: (context, constraints) {
            if (files.isEmpty) {
              return const SizedBox();
            }
            if (constraints.maxWidth >= UploadReviewView.wideFrom) {
              final lookingAt = files.contains(_lookingAt)
                  ? _lookingAt!
                  : files.first;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: UploadReviewView.listWidth,
                    child: _list(
                      files,
                      lookingAt: lookingAt,
                      onTap: (file) => setState(() => _lookingAt = file),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    // What covers the left of the screen covers the list.
                    child: MediaQuery.removePadding(
                      context: context,
                      removeLeft: true,
                      child: _FilePreview(
                        key: ObjectKey(lookingAt),
                        review: _review,
                        file: lookingAt,
                        onDrop: () => _drop(lookingAt),
                      ),
                    ),
                  ),
                ],
              );
            }
            if (files.length == 1) {
              final file = files.single;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.header != null) _header(),
                  Expanded(
                    // The submit bar below it keeps clear of the system's bar.
                    child: MediaQuery.removePadding(
                      context: context,
                      removeBottom: true,
                      child: _FilePreview(
                        key: ObjectKey(file),
                        review: _review,
                        file: file,
                        onDrop: () => _drop(file),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _SubmitBar(
                    review: _review,
                    onAddFiles: widget.onAddFiles,
                    onSubmit: widget.onSubmit,
                    submitting: widget.submitting,
                  ),
                ],
              );
            }
            return _list(files, lookingAt: null, onTap: _open);
          },
        );
      },
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: widget.header,
  );

  Widget _list(
    List<FileUnderReview> files, {
    required FileUnderReview? lookingAt,
    required void Function(FileUnderReview file) onTap,
  }) {
    final theme = Theme.of(context);
    final unreadable = _review.unreadable.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.header != null) _header(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  [
                    if (files.length == 1)
                      '1 file'
                    else
                      '${files.length} files',
                    if (unreadable == 1)
                      '1 is not a score and will not be uploaded'
                    else if (unreadable > 1)
                      '$unreadable are not scores and will not be uploaded',
                  ].join(', '),
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (unreadable > 0)
                TextButton(
                  onPressed: _review.dropUnreadable,
                  child: Text(unreadable == 1 ? 'Remove it' : 'Remove them'),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: files.length,
            itemBuilder: (context, index) => _FileRow(
              file: files[index],
              selected: files[index] == lookingAt,
              onTap: () => onTap(files[index]),
              onDrop: () => _drop(files[index]),
            ),
          ),
        ),
        const Divider(height: 1),
        _SubmitBar(
          review: _review,
          onAddFiles: widget.onAddFiles,
          onSubmit: widget.onSubmit,
          submitting: widget.submitting,
        ),
      ],
    );
  }
}

class const _FileRow({
  required final FileUnderReview file,
  required final bool selected,
  required final VoidCallback onTap,
  required final VoidCallback onDrop,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listing = file.listing;
    final unreadable = file.unreadable;
    final cannotBeDrawn = file.cannotBeDrawn;
    final error = TextStyle(color: theme.colorScheme.error);
    final composers = listing?.creators.composers ?? const [];

    return ListTile(
      selected: selected,
      onTap: onTap,
      leading: SizedBox.square(
        dimension: 24,
        child: unreadable != null
            ? Icon(Icons.error, color: theme.colorScheme.error)
            : cannotBeDrawn != null
            ? Icon(Icons.warning_amber, color: theme.colorScheme.error)
            : listing != null
            ? const Icon(Icons.music_note)
            : Icon(Icons.hourglass_empty, color: theme.colorScheme.outline),
      ),
      title: Text(
        listing?.title ?? file.file.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: unreadable != null
          ? Text(_reason(unreadable), style: error)
          : cannotBeDrawn != null
          ? Text('Cannot be drawn here', style: error)
          : listing == null
          ? const Text('Waiting to be read')
          : Text(
              [
                if (composers.isNotEmpty) composers.join(', '),
                file.file.name,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
      trailing: IconButton(
        tooltip: 'Remove from the upload',
        icon: const Icon(Icons.remove_circle_outline),
        onPressed: onDrop,
      ),
    );
  }
}

/// A file looked at on a phone, as a page of its own over the list.
class const _FilePage({
  required final UploadReview review,
  required final FileUnderReview first,
}) extends StatefulWidget {
  @override
  State<_FilePage> createState() => _FilePageState();
}

class _FilePageState() extends State<_FilePage> {
  late FileUnderReview _file = widget.first;

  void _drop() {
    final files = widget.review.files;
    final index = files.indexOf(_file);
    widget.review.drop(_file);
    final left = widget.review.files;
    if (left.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _file = left[math.min(index, left.length - 1)]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.review,
      builder: (context, _) {
        final files = widget.review.files;
        final index = files.indexOf(_file);
        return Scaffold(
          appBar: AppBar(
            title: Text(index < 0 ? '' : '${index + 1} of ${files.length}'),
            actions: [
              IconButton(
                tooltip: 'The file before',
                icon: const Icon(Icons.chevron_left),
                onPressed: index > 0
                    ? () => setState(() => _file = files[index - 1])
                    : null,
              ),
              IconButton(
                tooltip: 'The file after',
                icon: const Icon(Icons.chevron_right),
                onPressed: index >= 0 && index < files.length - 1
                    ? () => setState(() => _file = files[index + 1])
                    : null,
              ),
            ],
          ),
          body: index < 0
              ? const SizedBox()
              : _FilePreview(
                  key: ObjectKey(_file),
                  review: widget.review,
                  file: _file,
                  onDrop: _drop,
                ),
        );
      },
    );
  }
}

/// One file, read and drawn while it is on screen.
///
/// It is read when it is shown and the drawing is let go of when it is not —
/// which, keyed on the file, is whenever another one is shown — so that going
/// through a book draws one score at a time however many there are.
class const _FilePreview({
  super.key,
  required final UploadReview review,
  required final FileUnderReview file,
  required final VoidCallback onDrop,
}) extends StatefulWidget {
  @override
  State<_FilePreview> createState() => _FilePreviewState();
}

class _FilePreviewState() extends State<_FilePreview> {
  SheetController? _drawing;
  bool _read = false;

  @override
  void initState() {
    super.initState();
    unawaited(_readAndDraw());
  }

  Future<void> _readAndDraw() async {
    final musicXml = await widget.review.read(widget.file);
    // Gone by the time it was read is a file the player went past, and
    // drawing it would be drawing a score nobody looks at.
    if (!mounted) {
      return;
    }
    SheetController? drawing;
    if (musicXml != null) {
      try {
        drawing = SheetController(score: parseMusicXml(musicXml));
      } catch (error) {
        widget.review.cannotBeDrawn(widget.file, error);
      }
    }
    setState(() {
      _drawing = drawing;
      _read = true;
    });
  }

  @override
  void dispose() {
    _drawing?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final file = widget.file;
    final unreadable = file.unreadable;
    final listing = file.listing;

    if (unreadable != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Icon(Icons.error, color: theme.colorScheme.error, size: 40),
              Text(file.file.name, style: theme.textTheme.titleMedium),
              Text(
                '${_reason(unreadable)}\n\nIt will not be uploaded.',
                textAlign: TextAlign.center,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.remove_circle_outline),
                label: const Text('Remove from the upload'),
                onPressed: widget.onDrop,
              ),
            ],
          ),
        ),
      );
    }
    if (!_read || listing == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            const CircularProgressIndicator(),
            Text('Reading ${file.file.name}…'),
          ],
        ),
      );
    }
    return ScorePreview(
      listing: listing,
      fileName: file.file.name,
      drawing: _drawing,
      cannotBeDrawn: file.cannotBeDrawn,
      action: IconButton(
        tooltip: 'Remove from the upload',
        icon: const Icon(Icons.remove_circle_outline),
        onPressed: widget.onDrop,
      ),
    );
  }
}

class const _SubmitBar({
  required final UploadReview review,
  required final VoidCallback onAddFiles,
  required final VoidCallback onSubmit,
  required final bool submitting,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = review.toUpload.length;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add scores'),
              onPressed: submitting ? null : onAddFiles,
            ),
            FilledButton.icon(
              icon: submitting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(
                count == 1 ? 'Upload the score' : 'Upload $count scores',
              ),
              onPressed: count == 0 || submitting ? null : onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Why a file is not a score, in words for the player: a file that is not one
/// is the problem they can do something about, and "FormatException:" in front
/// of it says nothing to them.
String _reason(Object unreadable) =>
    unreadable is FormatException ? unreadable.message : '$unreadable';
