import 'package:score/features/upgrade/models.dart';
import 'package:score/storage/record_store.dart';

class OwedChangesStore({
  required super.client,
}) extends SembastStore<OwedChange> {
  this
    : super(
        storeName: 'owed_changes',
        fromJson: OwedChange.fromJson,
        toJson: (value) => value.toJson(),
        idOf: (value) => value.key,
        idFieldKey: 'id',
      );
}
