import 'dart:async';

import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/storage/viewed_collections_store.dart';
import 'package:score/features/scores/search.dart';
import 'package:score/notifiers/store_notifier.dart';
import 'package:score/storage/clients.dart';

typedef CollectionsChanges = Stream<List<Collection>>;
typedef ViewedCollectionChanges = Stream<List<ViewedCollection>>;

class CollectionsNotifier({
  required final CollectionsChanges collectionsChanges,
  required ViewedCollectionChanges viewedCollectionChanges,
}) extends StreamNotifier<List<Collection>> {
  this : super(initial: const []) {
    follow(collectionsChanges);
    _viewedSubscription = viewedCollectionChanges.listen((viewed) {
      _lastViewedAt = {
        for (final collection in viewed)
          collection.collectionId: collection.lastViewedAt,
      };
      notifyListeners();
    });
  }

  late final StreamSubscription<List<ViewedCollection>> _viewedSubscription;
  Map<String, DateTime> _lastViewedAt = const {};

  /// The last opened on top, as the scores are; the ones never opened on this
  /// device after them, by title, whatever its case or accents.
  List<Collection> get collections => [...value]
    ..sort((a, b) {
      final byViewed = (_lastViewedAt[b.id] ?? beginningOfTime).compareTo(
        _lastViewedAt[a.id] ?? beginningOfTime,
      );
      return byViewed != 0
          ? byViewed
          : forSearch(a.displayTitle).compareTo(forSearch(b.displayTitle));
    });

  Collection? getCollection(String collectionId) {
    return value
        .where((collection) => collection.id == collectionId)
        .firstOrNull;
  }

  @override
  void dispose() {
    unawaited(_viewedSubscription.cancel());
    super.dispose();
  }
}
