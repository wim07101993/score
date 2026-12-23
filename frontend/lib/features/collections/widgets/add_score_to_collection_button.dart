import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/behaviours/save_collection.dart';
import 'package:score/features/collections/behaviours/save_collection_entry.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/router.dart';
import 'package:score/widgets/exceptions.dart';

class const AddScoreToCollectionButton({
  super.key,
  required final String scoreId,
}) extends StatelessWidget {
  Future<void> onTap(BuildContext context) async {
    final selected = await showDialog<_CollectionSelection>(
      context: context,
      builder: (context) => const SelectCollectionDialog(),
    );
    if (!context.mounted || selected == null) {
      return;
    }
    switch (selected) {
      case _NewCollection():
        await addScoreToNewCollection(context);
      case _ExistingCollection(:final collectionId):
        await addScoreToCollection(context, collectionId);
    }
  }

  Future<void> addScoreToNewCollection(BuildContext context) async {
    final created = await GetIt.I<SaveCollection>()(
      const SaveCollectionParams(title: ''),
    );
    if (!context.mounted) {
      return;
    }
    switch (created) {
      case Failed<Collection>(reason: final exception):
        await showExceptionDialog(
          context,
          title: 'Failed to create a collection',
          message: exception.toString(),
        );
      case Success<Collection>(value: final collection):
        if (await addScoreToCollection(context, collection.id) &&
            context.mounted) {
          await context.router.push(
            CollectionDetailRoute(collectionId: collection.id),
          );
        }
    }
  }

  Future<bool> addScoreToCollection(
    BuildContext context,
    String collectionId,
  ) async {
    final result = await GetIt.I<SaveCollectionEntry>()(
      SaveCollectionEntryParams(
        collectionId: collectionId,
        scoreId: scoreId,
      ),
    );
    if (!context.mounted) {
      return false;
    }
    switch (result) {
      case Success<Collection>():
        return true;
      case Failed(reason: final exception):
        await showExceptionDialog(
          context,
          title: 'Failed to add the score to the collection',
          message: exception.toString(),
        );
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Add to a collection',
      icon: const Icon(Icons.library_add_outlined),
      onPressed: () => onTap(context),
    );
  }
}

class const SelectCollectionDialog({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SimpleDialog(
      title: const Text('Add to which collection?'),
      children: [
        ValueListenableBuilder(
          valueListenable: GetIt.I<CollectionsNotifier>(),
          builder: (context, _, _) {
            final editableCollections = GetIt.I<CollectionsNotifier>()
                .collections
                .where(
                  (collection) => collection.canEdit,
                );
            return Column(
              children: [
                for (final collection in editableCollections)
                  SimpleDialogOption(
                    onPressed: () {
                      Navigator.of(context)
                          .pop(_ExistingCollection(collection.id));
                    },
                    child: Text(collection.title),
                  ),
              ],
            );
          },
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.of(context).pop(const _NewCollection()),
          child: const Row(
            children: [
              Icon(Icons.add, size: 20),
              SizedBox(width: 8),
              Text('A new collection…'),
            ],
          ),
        ),
      ],
    );
  }
}

sealed class const _CollectionSelection();

class const _ExistingCollection(final String collectionId)
    extends _CollectionSelection;

class const _NewCollection() extends _CollectionSelection;
