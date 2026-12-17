import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/sets/behaviours/save_set.dart';
import 'package:score/features/sets/behaviours/save_set_entry.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/router.dart';
import 'package:score/widgets/exceptions.dart';

class const AddScoreToSetButton({
  super.key,
  required final String scoreId,
}) extends StatelessWidget {
  Future<void> onTap(BuildContext context) async {
    final selected = await showDialog<_SetSelection>(
      context: context,
      builder: (context) => const SelectSetDialog(),
    );
    if (!context.mounted || selected == null) {
      return;
    }
    switch (selected) {
      case _NewSet():
        await addScoreToNewSet(context);
      case _ExistingSet(:final setId):
        await addScoreToSet(context, setId);
    }
  }

  Future<void> addScoreToNewSet(BuildContext context) async {
    final created = await GetIt.I<SaveSet>()(const SaveSetParams(title: ''));
    if (!context.mounted) {
      return;
    }
    switch (created) {
      case Failed<ScoreSet>(reason: final exception):
        await showExceptionDialog(
          context,
          title: 'Failed to create a set',
          message: exception.toString(),
        );
      case Success<ScoreSet>(value: final set):
        if (await addScoreToSet(context, set.id) && context.mounted) {
          await context.router.push(SetDetailRoute(setId: set.id));
        }
    }
  }

  Future<bool> addScoreToSet(BuildContext context, String setId) async {
    final result = await GetIt.I<SaveSetEntry>()(
      SaveSetEntryParams(setId: setId, scoreId: scoreId),
    );
    if (!context.mounted) {
      return false;
    }
    switch (result) {
      case Success():
        return true;
      case Failed<ScoreSet>(reason: final exception):
        await showExceptionDialog(
          context,
          title: 'Failed to add the score to the set',
          message: exception.toString(),
        );
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Add to a set',
      icon: const Icon(Icons.playlist_add),
      onPressed: () => onTap(context),
    );
  }
}

class const SelectSetDialog({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SimpleDialog(
      title: const Text('Add to which set?'),
      children: [
        ValueListenableBuilder(
          valueListenable: GetIt.I<SetsNotifier>(),
          builder: (context, _, _) => Column(
            children: [
              for (final set in GetIt.I<SetsNotifier>().sets.where(
                (set) => set.isOwner,
              ))
                SimpleDialogOption(
                  onPressed: () =>
                      Navigator.of(context).pop(_ExistingSet(set.id)),
                  child: Text(set.title),
                ),
            ],
          ),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.of(context).pop(const _NewSet()),
          child: const Row(
            children: [
              Icon(Icons.add, size: 20),
              SizedBox(width: 8),
              Text('A new set…'),
            ],
          ),
        ),
      ],
    );
  }
}

sealed class const _SetSelection();

class const _ExistingSet(final String setId) extends _SetSelection;

class const _NewSet() extends _SetSelection;
