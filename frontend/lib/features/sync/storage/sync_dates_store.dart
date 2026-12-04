import 'package:score/helpers/json_map_extensions.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/record_store.dart';

class SyncDatesStore({
  required super.client,
}) extends SembastStore<SyncDate> {
  this
    : super(
        storeName: 'sync_dates',
        fromJson: SyncDate.fromJson,
        toJson: (value) => value.toJson(),
        idOf: (value) => value.what,
        idFieldKey: 'what',
      );

  Future<DateTime> lastSyncedAt(String what) async =>
      (await get(what))?.lastSyncedAt ?? beginningOfTime;

  Future<void> keepLastSyncedAt(String what, DateTime at) =>
      put(SyncDate(what: what, lastSyncedAt: at));
}

class const SyncDate({
  required final String what,

  required final DateTime lastSyncedAt,
}) {
  factory SyncDate.fromJson(Map json) {
    return SyncDate(
      what: '${json['what']}',
      lastSyncedAt:
          json.get('last_synced_at', parser: DateTime.tryParse) ??
          beginningOfTime,
    );
  }

  Map<String, Object?> toJson() => {
    'what': what,
    'last_synced_at': lastSyncedAt.toUtc().toIso8601String(),
  };
}
