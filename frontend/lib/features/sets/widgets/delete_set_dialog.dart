import 'package:material_ui/material_ui.dart';
import 'package:score/widgets/confirm_delete_button.dart';
import 'package:score/widgets/keep_button.dart';

/// What the owner of a set said to delete when asked.
enum SetDeletion() {
  setOnly,
  setAndItsScores,
}

/// Asks the owner whether a set is to be deleted, and, when they may, whether
/// the scores in it go with it.
///
/// Most gigs play what the library already has, but the music of a one-off,
/// a wedding with the couple's songs, is often uploaded for it and wanted by
/// nobody after: deleting the set and leaving those behind would leave the
/// library to be cleaned out one score at a time. So the scores can go along,
/// but only when asked for: they are the library everybody reads from, deleted
/// for everybody, and cannot be brought back, while the set is only the
/// owner's. That is why it is not ticked to begin with, and why it is only
/// offered to somebody who may delete scores at all.
///
/// Pops with what is to be deleted, or with nothing when the set is to be
/// kept.
class const DeleteSetDialog({
  super.key,
  required final bool offersItsScores,
}) extends StatefulWidget {
  @override
  State<DeleteSetDialog> createState() => _DeleteSetDialogState();
}

class _DeleteSetDialogState() extends State<DeleteSetDialog> {
  bool _withItsScores = false;

  @override
  Widget build(BuildContext context) {
    const scoresStay = Text('The scores in it stay where they are.');
    return AlertDialog(
      title: const Text('Delete this set?'),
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
                    'cannot be brought back. A score that is also in another '
                    'set or in a collection is kept.',
                  )
                else
                  scoresStay,
              ],
            ),
      actions: [
        KeepButton(onPressed: () => Navigator.of(context).pop()),
        ConfirmDeleteButton(
          onPressed: () => Navigator.of(context).pop(
            _withItsScores ? SetDeletion.setAndItsScores : SetDeletion.setOnly,
          ),
        ),
      ],
    );
  }
}
