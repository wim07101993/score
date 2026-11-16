import 'package:score/features/sets/models.dart';
import 'package:score/notifiers/store_notifier.dart';

typedef SetChanges = Stream<List<ScoreSet>>;

class SetsNotifier({
  required final SetChanges setChanges,
}) extends StreamNotifier<List<ScoreSet>> {
  this : super(initial: []) {
    follow(setChanges);
  }

  List<ScoreSet> get sets =>
      value..sort((a, b) => b.lastChangedAt.compareTo(a.lastChangedAt));

  ScoreSet? getSet(String setId) {
    return value.where((set) => set.id == setId).firstOrNull;
  }
}
