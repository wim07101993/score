import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/collections/storage/viewed_collections_store.dart';

import '../../test_stores.dart';

Collection _collection(String title, {String? id}) => Collection(
  id: id ?? title,
  title: title,
  description: '',
  entries: const [],
  sharedWith: const [],
  isOwner: true,
  canEdit: true,
  lastChangedAt: DateTime.utc(2026),
);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late Stores store;
  late ViewedCollectionsStore viewed;
  late CollectionsNotifier collections;

  setUp(() async {
    store = await Stores.inMemory();
    viewed = ViewedCollectionsStore(client: store.databases.data);
    collections = CollectionsNotifier(
      collectionsChanges: store.collections.watchAll(),
      viewedCollectionChanges: viewed.watchAll(),
    );
    addTearDown(collections.dispose);
  });

  test('follows the store without the deleted ones', () async {
    await store.collections.putAll([
      _collection('old'),
      _collection('new'),
      _collection('gone'),
    ]);
    await store.collections.removeWithIds(['gone']);
    await _settle();

    expect(collections.collections.map((collection) => collection.id), [
      'new',
      'old',
    ]);
    expect(collections.getCollection('gone'), isNull);
    expect(collections.getCollection('old')?.title, 'old');
  });

  test(
    'lists the collections never opened by title, whatever their case or accents',
    () async {
      await store.collections.putAll([
        _collection('cherry'),
        _collection('Éclair'),
        _collection('Banana'),
        _collection('apple'),
      ]);
      await _settle();

      expect(collections.collections.map((collection) => collection.title), [
        'apple',
        'Banana',
        'cherry',
        'Éclair',
      ]);
    },
  );

  test('puts the last opened on top, before the ones never opened', () async {
    await store.collections.putAll([
      _collection('apple'),
      _collection('Banana'),
      _collection('cherry'),
      _collection('date'),
    ]);
    await viewed.putAll([
      ViewedCollection(
        collectionId: 'cherry',
        lastViewedAt: DateTime.utc(2026, 2),
      ),
      ViewedCollection(
        collectionId: 'Banana',
        lastViewedAt: DateTime.utc(2026, 3),
      ),
    ]);
    await _settle();

    expect(collections.collections.map((collection) => collection.title), [
      'Banana',
      'cherry',
      'apple',
      'date',
    ]);
  });

  test('leaves what it follows in the order it came', () async {
    // The store hands them over by id, which is not the order of the titles.
    await store.collections.putAll([
      _collection('zebra', id: '1'),
      _collection('apple', id: '2'),
    ]);
    await _settle();

    expect(collections.collections.map((collection) => collection.title), [
      'apple',
      'zebra',
    ]);
    expect(collections.value.map((collection) => collection.title), [
      'zebra',
      'apple',
    ]);
  });
}
