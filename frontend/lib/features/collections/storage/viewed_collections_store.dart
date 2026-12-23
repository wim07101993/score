import 'package:score/helpers/json_map_extensions.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/record_store.dart';

/// When each collection was last opened on this device, to put the ones in use on
/// top of the list. Kept apart from the collections themselves: those are written
/// over with whatever the server says, and this the server never hears of.
class ViewedCollectionsStore({
  required super.client,
}) extends SembastStore<ViewedCollection> {
  this
    : super(
        storeName: 'viewed_collections',
        fromJson: ViewedCollection.fromJson,
        toJson: (value) => value.toJson(),
        idOf: (value) => value.collectionId,
        idFieldKey: 'collection_id',
      );
}

class const ViewedCollection({
  required final String collectionId,
  required final DateTime lastViewedAt,
}) {
  factory fromJson(Map json) {
    return ViewedCollection(
      collectionId: '${json['collection_id']}',
      lastViewedAt:
          json.get('last_viewed_at', parser: DateTime.tryParse) ??
          beginningOfTime,
    );
  }

  Map<String, Object?> toJson() => {
    'collection_id': collectionId,
    'last_viewed_at': lastViewedAt.toUtc().toIso8601String(),
  };
}
