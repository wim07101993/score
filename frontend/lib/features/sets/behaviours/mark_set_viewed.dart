import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/storage/viewed_sets_store.dart';

class MarkSetViewed({
  super.monitor,
  required final ViewedSetsStore store,
}) extends Behaviour<String, void> {
  @override
  String get description => 'mark set viewed';

  @override
  Future<void> action(String setId, BehaviourTrack? track) =>
      store.put(ViewedSet(setId: setId, lastViewedAt: DateTime.now()));
}
