import 'package:behaviour/behaviour.dart';
import 'package:score/features/collections/behaviours/get_collection.dart';
import 'package:score/features/collections/models.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/storage/api_exception.dart';
import 'package:uuid/uuid.dart';

class const SaveCollectionEntryParams({
  required final String collectionId,
  final String? id,
  final String? scoreId,
  final String? title,
  final String? description,
  final int? transposition,
});

class SaveCollectionEntry({
  super.monitor,
  required final CollectionsApi api,
  required final CollectionsDatabase db,
  required final FetchCollection fetch,
}) extends Behaviour<SaveCollectionEntryParams, Collection> {
  static const _uuid = Uuid();

  @override
  String get description => 'save collection entry';

  @override
  Future<Collection> action(
    SaveCollectionEntryParams input,
    BehaviourTrack? track,
  ) async {
    final collectionId = input.collectionId;
    track?.addAttribute('collection', collectionId);
    final collection = await db.get(collectionId);
    final entries = collection?.entries ?? const <CollectionEntry>[];

    final entryId = input.id ?? _uuid.v4();
    final known = entries
        .where((candidate) => candidate.id == entryId)
        .firstOrNull;
    if (input.id != null && known == null && scoreIdOf(input.scoreId) == null) {
      return collection ??
          await fetch.action(collectionId, track) ??
          (throw Exception('the collection is no longer on this device'));
    }
    final score = scoreIdOf(input.scoreId);
    if (score == null && known == null) {
      throw const PieceWithoutAScoreException();
    }

    if (score != null && score != known?.scoreId) {
      final alreadyIn = entries
          .where(
            (candidate) =>
                candidate.id != entryId && candidate.scoreId == score,
          )
          .firstOrNull;
      if (alreadyIn != null) {
        throw ScoreAlreadyInCollectionException(
          entryId: alreadyIn.id,
          problem: null,
        );
      }
    }

    final CollectionEntry saved;
    try {
      saved = await api.putEntry(collectionId, entryId, {
        // Only what was changed. What is left out the server keeps as it is,
        // which may be newer than what this device knows. Without a score it
        // does not put back a piece somebody else took out.
        'score_id': ?score,
        'title': ?input.title?.trim(),
        // A new piece has all of it: the servers from before there were titles
        // do not take one without.
        'description': ?(input.description ?? (input.id == null ? '' : null)),
        if (input.transposition ?? (input.id == null ? 0 : null)
            case final semitones?)
          'transposition': semitones.clamp(
            ScoreViewSettings.minTransposition,
            ScoreViewSettings.maxTransposition,
          ),
      });
    } on ScoreAlreadyInCollectionException {
      await fetch.action(collectionId, track);
      rethrow;
    } on ApiException catch (error) {
      if (error.errorCode == ErrorCode.collectionEntryNotFound) {
        await fetch.action(collectionId, track);
      }
      rethrow;
    }

    final updated = await db.updateExisting(
      collectionId,
      (current) => current.copyWith(
        entries: [
          ...current.entries.where((entry) => entry.id != entryId),
          // A change that is answered after the piece was taken out here does
          // not bring it back.
          if (score != null ||
              current.entries.any((entry) => entry.id == entryId))
            saved,
        ],
      ),
    );
    return updated ??
        await fetch.action(collectionId, track) ??
        (throw Exception(
          'failed to read back the collection which was just saved',
        ));
  }
}
