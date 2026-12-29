import 'package:behaviour/behaviour.dart';
import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';

class const SaveSetEntryAnnotationsParams({
  required final String setId,
  required final String entryId,

  /// Everything that is drawn on the entry, and not only what is new.
  required final List<Stroke> strokes,
});

/// Keeps what the player pencilled on the music of an entry. Like everything
/// else it is written to the server first, and kept on the device once the
/// server has taken it.
class SaveSetEntryAnnotations({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase db,
}) extends Behaviour<SaveSetEntryAnnotationsParams, void> {
  @override
  String get description => 'save set entry annotations';

  @override
  Future<void> action(
    SaveSetEntryAnnotationsParams input,
    BehaviourTrack? track,
  ) async {
    track?.addAttribute('set', input.setId);
    final saved = await api.putEntryAnnotations(
      input.setId,
      input.entryId,
      input.strokes,
    );
    await db.updateExisting(
      input.setId,
      (latest) => latest.copyWith(
        entries: latest.entries
            .map(
              (entry) => entry.id == input.entryId
                  ? entry.copyWith(strokes: saved)
                  : entry,
            )
            .toList(growable: false),
      ),
    );
  }
}
