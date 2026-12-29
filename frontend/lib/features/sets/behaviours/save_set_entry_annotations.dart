import 'package:behaviour/behaviour.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/sets/unsent_annotations.dart';

/// Keeps what the player drew and erased on the music of an entry on the
/// device, to be sent by `SendUnsentAnnotations`.
///
/// Unlike everything else about a set it does not go to the server first: it is
/// drawn while playing, which is where there is no network, and it cannot be in
/// anybody's way as nobody else sees it.
class SaveSetEntryAnnotations({
  super.monitor,
  required final SetsDatabase db,
}) extends Behaviour<UnsentAnnotations, void> {
  @override
  String get description => 'save set entry annotations';

  @override
  Future<void> action(UnsentAnnotations input, BehaviourTrack? track) async {
    track?.addAttribute('set', input.setId);
    await db.addUnsentAnnotations(input);
  }
}
