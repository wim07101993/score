import 'dart:async';

import 'package:score/features/scores/search.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/viewed_sets_store.dart';
import 'package:score/notifiers/store_notifier.dart';
import 'package:score/storage/clients.dart';

typedef SetChanges = Stream<List<ScoreSet>>;
typedef ViewedSetChanges = Stream<List<ViewedSet>>;

class SetsNotifier({
  required final SetChanges setChanges,
  required ViewedSetChanges viewedSetChanges,
}) extends StreamNotifier<List<ScoreSet>> {
  this : super(initial: []) {
    follow(setChanges);
    _viewedSubscription = viewedSetChanges.listen((viewed) {
      _lastViewedAt = {for (final set in viewed) set.setId: set.lastViewedAt};
      notifyListeners();
    });
  }

  late final StreamSubscription<List<ViewedSet>> _viewedSubscription;
  Map<String, DateTime> _lastViewedAt = const {};

  /// The last opened on top, as the scores are; the ones never opened on this
  /// device after them, by title, whatever its case or accents.
  List<ScoreSet> get sets => [...value]
    ..sort((a, b) {
      final byViewed = (_lastViewedAt[b.id] ?? beginningOfTime).compareTo(
        _lastViewedAt[a.id] ?? beginningOfTime,
      );
      return byViewed != 0
          ? byViewed
          : forSearch(a.displayTitle).compareTo(forSearch(b.displayTitle));
    });

  ScoreSet? getSet(String setId) {
    return value.where((set) => set.id == setId).firstOrNull;
  }

  @override
  void dispose() {
    unawaited(_viewedSubscription.cancel());
    super.dispose();
  }
}
