import 'package:behaviour/behaviour.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/upgrade/models.dart';
import 'package:score/features/upgrade/storage/owed_changes_store.dart';
import 'package:score/storage/api_exception.dart';

class SendOwedChanges({
  super.monitor,
  required final OwedChangesStore owed,
  required final SetsApi sets,
  required final CollectionsApi collections,
  required final Logger logger,
}) extends BehaviourWithoutInput<void> {
  static const _retriedLater = {401, 408, 429};

  @override
  String get description =>
      'sending what the previous version still owed the server';

  @override
  Future<void> action(BehaviourTrack? track) async {
    final changes = await owed.getAll();
    if (changes.isEmpty || !await sets.canBeReached()) {
      return;
    }
    for (final change in changes) {
      var remaining = change;
      final isSet = change.kind == OwedChange.sets;

      Future<bool> settled(Future<void> Function() send) async {
        try {
          await send();
          return true;
        } on ScoreAlreadyInCollectionException {
          return true;
        } on ApiException catch (error) {
          final status = error.statusCode;
          if (status == null ||
              status >= 500 ||
              _retriedLater.contains(status)) {
            return false;
          }
          logger.warning(
            'the server refused what was owed about ${change.key}, it is '
            'given up',
            error,
          );
          return true;
        }
      }

      Future<void> keepRemaining(OwedChange next) async {
        remaining = next;
        if (next.isSettled) {
          await owed.remove(next.key);
        } else {
          await owed.put(next);
        }
      }

      if (change.deleted) {
        final sent = await settled(
          () => isSet
              ? sets.deleteSet(change.id)
              : collections.deleteCollection(change.id),
        );
        if (!sent) {
          return;
        }
        await owed.remove(change.key);
        continue;
      }

      if (remaining.write case final write?) {
        final sent = await settled(
          () => isSet
              ? sets.putSet(change.id, write)
              : collections.putCollection(change.id, write),
        );
        if (!sent) {
          return;
        }
        await keepRemaining(remaining.withoutWrite());
      }

      for (final entryId in change.entryDeletes) {
        final sent = await settled(
          () => isSet
              ? sets.deleteEntry(change.id, entryId)
              : collections.deleteEntry(change.id, entryId),
        );
        if (!sent) {
          return;
        }
        await keepRemaining(remaining.withoutEntryDelete(entryId));
      }

      for (final entryWrite in change.entryWrites) {
        final entryId = '${entryWrite['id']}';
        final body = Map.of(entryWrite)..remove('id');
        final sent = await settled(
          () => isSet
              ? sets.putEntry(change.id, entryId, body)
              : collections.putEntry(change.id, entryId, body),
        );
        if (!sent) {
          return;
        }
        await keepRemaining(remaining.withoutEntryWrite(entryWrite));
      }

      for (final view in change.views) {
        final entryId = '${view['entry_id']}';
        final body = Map.of(view)..remove('entry_id');
        final sent = await settled(
          () => isSet
              ? sets.putEntryView(change.id, entryId, body)
              : collections.putEntryView(change.id, entryId, body),
        );
        if (!sent) {
          return;
        }
        await keepRemaining(remaining.withoutView(view));
      }
    }
  }
}
