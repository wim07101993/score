import 'package:behaviour/behaviour.dart';
import 'package:score/features/upgrade/models.dart';
import 'package:score/features/upgrade/storage/owed_changes_store.dart';
import 'package:score/features/upgrade/storage/previous_version_store.dart';
import 'package:score/helpers/json_map_extensions.dart';
import 'package:score/storage/clients.dart';

class TakeOverOwedChanges({
  super.monitor,
  required final PreviousVersionStore previous,
  required final OwedChangesStore owed,
}) extends BehaviourWithoutInput<void> {
  static const _doneKey = 'owed_changes_taken_over';

  @override
  String get description =>
      'taking over what the previous version still owed the server';

  @override
  Future<void> action(BehaviourTrack? track) async {
    if (await previous.setting(_doneKey) != null) {
      return;
    }
    for (final kind in [OwedChange.sets, OwedChange.collections]) {
      for (final record in await previous.records(kind)) {
        final id = '${record['id']}';
        final pendingChange = record.get<String>('pending_change');
        if (record['deleted_at'] != null) {
          await previous.removeRecord(kind, id);
          if (pendingChange == 'delete') {
            await owed.put(OwedChange(kind: kind, id: id, deleted: true));
          }
          continue;
        }

        final entries = record.getList<Map>('entries');
        Map<String, Object?>? entryOf(String entryId) => entries
            .where((entry) => '${entry['id']}' == entryId)
            .firstOrNull
            ?.cast<String, Object?>();

        final pendingEntries = record.getList<Map>('pending_entries');
        final entryDeletes = pendingEntries
            .where((entry) => entry['action'] == 'delete')
            .map((entry) => '${entry['id']}')
            .toList(growable: false);
        final entryWrites = pendingEntries
            .where((entry) => entry['action'] == 'write')
            .map((entry) => entryOf('${entry['id']}'))
            .nonNulls
            .map(
              (entry) => {
                'id': entry['id'],
                'score_id': entry['score_id'],
                'description': entry['description'] ?? '',
                'transposition': entry['transposition'] ?? 0,
                if (kind == OwedChange.sets)
                  'position': entries.indexWhere(
                    (candidate) => candidate['id'] == entry['id'],
                  ),
              },
            )
            .toList(growable: false);
        final views = record
            .getList<Object>('pending_views')
            .map((entryId) => entryOf('$entryId'))
            .nonNulls
            .where((entry) => entry['view'] is Map)
            .map(
              (entry) => {
                'entry_id': entry['id'],
                ...(entry['view']! as Map).cast<String, Object?>(),
              },
            )
            .toList(growable: false);
        final change = OwedChange(
          kind: kind,
          id: id,
          write: pendingChange == 'write'
              ? {
                  'title': record['title'] ?? '',
                  'description': record['description'] ?? '',
                  'shared_with': record['shared_with'] ?? const <String>[],
                }
              : null,
          entryDeletes: entryDeletes,
          entryWrites: entryWrites,
          views: views,
        );
        if (change.isSettled) {
          continue;
        }
        await owed.put(change);
        await previous.putRecord(kind, id, {
          ...record,
          'last_changed_at': beginningOfTime.toIso8601String(),
        });
      }
    }
    await previous.keepSetting(_doneKey, 'true');
  }
}
