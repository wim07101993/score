import 'package:material_ui/material_ui.dart';
import 'package:score/widgets/confirm_delete_button.dart';
import 'package:score/widgets/keep_button.dart';

/// What the owner of a collection said to delete when asked.
enum CollectionDeletion() {
  collectionOnly,
  collectionAndItsScores,
}

/// Asks the owner whether a collection is to be deleted, and, when they may,
/// whether the scores in it go with it.
///
/// A collection is usually a book, and the scores in it were often uploaded
/// for it, all at once: deleting the book and leaving two hundred scores
/// behind that nobody wanted on their own would leave the library to be
/// cleaned out one score at a time. So the scores can go along, but only when
/// asked for: they are the library everybody reads from, deleted for
/// everybody, and cannot be brought back, while the collection is only the
/// owner's. That is why it is not ticked to begin with, and why it is only
/// offered to somebody who may delete scores at all.
///
/// Pops with what is to be deleted, or with nothing when the collection is to
/// be kept.
class const DeleteCollectionDialog({
  super.key,
  required final bool offersItsScores,
}) extends StatefulWidget {
  @override
  State<DeleteCollectionDialog> createState() => _DeleteCollectionDialogState();
}

class _DeleteCollectionDialogState() extends State<DeleteCollectionDialog> {
  bool _withItsScores = false;

  @override
  Widget build(BuildContext context) {
    const scoresStay = Text('The scores in it stay where they are.');
    return AlertDialog(
      title: const Text('Delete this collection?'),
      content: !widget.offersItsScores
          ? scoresStay
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _withItsScores,
                  onChanged: (value) =>
                      setState(() => _withItsScores = value ?? false),
                  title: const Text('Delete the scores in it as well'),
                ),
                const SizedBox(height: 8),
                if (_withItsScores)
                  const Text(
                    'They are deleted for everybody, on every device, and '
                    'cannot be brought back. A score that is also in a set '
                    'or in another collection is kept.',
                  )
                else
                  scoresStay,
              ],
            ),
      actions: [
        KeepButton(onPressed: () => Navigator.of(context).pop()),
        ConfirmDeleteButton(
          onPressed: () => Navigator.of(context).pop(
            _withItsScores
                ? CollectionDeletion.collectionAndItsScores
                : CollectionDeletion.collectionOnly,
          ),
        ),
      ],
    );
  }
}
