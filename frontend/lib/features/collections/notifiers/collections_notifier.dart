import 'package:score/features/collections/models/collection.dart';
import 'package:score/notifiers/store_notifier.dart';

typedef CollectionsChanges = Stream<List<Collection>>;

class CollectionsNotifier({
  required final CollectionsChanges collectionsChanges,
}) extends StreamNotifier<List<Collection>> {
  this : super(initial: const []) {
    follow(collectionsChanges);
  }

  List<Collection> get collections =>
      value..sort((a, b) => b.lastChangedAt.compareTo(a.lastChangedAt));

  Collection? getCollection(String collectionId) {
    return value
        .where((collection) => collection.id == collectionId)
        .firstOrNull;
  }
}
