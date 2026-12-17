import 'package:score/helpers/json_map_extensions.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/record_store.dart';

/// When each set was last opened on this device, to put the ones in use on
/// top of the list. Kept apart from the sets themselves: those are written
/// over with whatever the server says, and this the server never hears of.
class ViewedSetsStore({
  required super.client,
}) extends SembastStore<ViewedSet> {
  this
    : super(
        storeName: 'viewed_sets',
        fromJson: ViewedSet.fromJson,
        toJson: (value) => value.toJson(),
        idOf: (value) => value.setId,
        idFieldKey: 'set_id',
      );
}

class const ViewedSet({
  required final String setId,
  required final DateTime lastViewedAt,
}) {
  factory fromJson(Map json) {
    return ViewedSet(
      setId: '${json['set_id']}',
      lastViewedAt:
          json.get('last_viewed_at', parser: DateTime.tryParse) ??
          beginningOfTime,
    );
  }

  Map<String, Object?> toJson() => {
    'set_id': setId,
    'last_viewed_at': lastViewedAt.toUtc().toIso8601String(),
  };
}
