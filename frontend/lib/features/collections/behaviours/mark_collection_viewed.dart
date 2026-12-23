import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/storage/viewed_collections_store.dart';

class MarkCollectionViewed({
  super.monitor,
  required final ViewedCollectionsStore store,
}) extends Behaviour<String, void> {
  @override
  String get description => 'mark collection viewed';

  @override
  Future<void> action(String collectionId, BehaviourTrack? track) => store.put(
    ViewedCollection(collectionId: collectionId, lastViewedAt: DateTime.now()),
  );
}
