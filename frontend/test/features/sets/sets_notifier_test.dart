import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/features/sets/storage/viewed_sets_store.dart';

import '../../test_stores.dart';

ScoreSet _set(String title, {String? id}) => ScoreSet(
  id: id ?? title,
  title: title,
  description: '',
  entries: const [],
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: DateTime.utc(2026),
);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late Stores store;
  late ViewedSetsStore viewed;
  late SetsNotifier sets;

  setUp(() async {
    store = await Stores.inMemory();
    viewed = ViewedSetsStore(client: store.databases.data);
    sets = SetsNotifier(
      setChanges: store.sets.watchAll(),
      viewedSetChanges: viewed.watchAll(),
    );
    addTearDown(sets.dispose);
  });

  test('follows the store without the deleted ones', () async {
    await store.sets.putAll([_set('old'), _set('new'), _set('gone')]);
    await store.sets.removeWithIds(['gone']);
    await _settle();

    expect(sets.sets.map((set) => set.id), ['new', 'old']);
    expect(sets.getSet('gone'), isNull);
    expect(sets.getSet('old')?.title, 'old');
  });

  test(
    'lists the sets never opened by title, whatever their case or accents',
    () async {
      await store.sets.putAll([
        _set('cherry'),
        _set('Éclair'),
        _set('Banana'),
        _set('apple'),
      ]);
      await _settle();

      expect(sets.sets.map((set) => set.title), [
        'apple',
        'Banana',
        'cherry',
        'Éclair',
      ]);
    },
  );

  test('puts the last opened on top, before the ones never opened', () async {
    await store.sets.putAll([
      _set('apple'),
      _set('Banana'),
      _set('cherry'),
      _set('date'),
    ]);
    await viewed.putAll([
      ViewedSet(setId: 'cherry', lastViewedAt: DateTime.utc(2026, 2)),
      ViewedSet(setId: 'Banana', lastViewedAt: DateTime.utc(2026, 3)),
    ]);
    await _settle();

    expect(sets.sets.map((set) => set.title), [
      'Banana',
      'cherry',
      'apple',
      'date',
    ]);
  });

  test('leaves what it follows in the order it came', () async {
    // The store hands them over by id, which is not the order of the titles.
    await store.sets.putAll([
      _set('zebra', id: '1'),
      _set('apple', id: '2'),
    ]);
    await _settle();

    expect(sets.sets.map((set) => set.title), ['apple', 'zebra']);
    expect(sets.value.map((set) => set.title), ['zebra', 'apple']);
  });
}
