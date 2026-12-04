import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/error_extensions.dart';
import 'package:score_api/score_api.dart' as api;
import 'package:tonik_util/tonik_util.dart';

class const SetsApi({
  required final ApiClientFactory clientFactory,
}) implements SyncApi<ScoreSet> {
  api.SetsApi get _api => clientFactory.build(api.SetsApi.new);

  @override
  Future<SyncChanges<ScoreSet>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async {
    final result = await _api.listSets(
      changesSince: since,
      changesUntil: until ?? endOfTime,
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.ListSetsResponse200(:final body) => (
          changed: body
              .whereType<api.ListedSetSet>()
              .map((el) => el.value.toScoreSet())
              .toList(growable: false),
          deleted: body
              .whereType<api.ListedSetDeletedResource>()
              .map(
                (el) => DeletedEntity(
                  id: el.value.id,
                  deletedAt: el.value.deletedAt,
                ),
              )
              .toList(growable: false),
        ),
        api.ListSetsResponse400(:final body) => throw body.toApiException(),
        api.ListSetsResponse401(:final body) => throw body.toApiException(),
        api.ListSetsResponse403(:final body) => throw body.toApiException(),
        api.ListSetsResponseDefault(:final body) => throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<ScoreSet?> getSet(String setId) async {
    final result = await _api.getSet(setId: setId);
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.GetSetResponse200(:final body) => body.toScoreSet(),
        api.GetSetResponse404(:final body)
            when body.errorCode == ErrorCode.setNotFound =>
          null,
        api.GetSetResponse400(:final body) => throw body.toApiException(),
        api.GetSetResponse401(:final body) => throw body.toApiException(),
        api.GetSetResponse403(:final body) => throw body.toApiException(),
        api.GetSetResponse404(:final body) => throw body.toApiException(),
        api.GetSetResponseDefault(:final body) => throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<ScoreSet> putSet(
    String setId,
    Map<String, Object?> writeSet,
  ) async {
    final result = await _api.putSet(
      setId: setId,
      body: api.WriteSet.fromJson(writeSet),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutSetResponse200(:final body) => body.toScoreSet(),
        api.PutSetResponse400(:final body) => throw body.toApiException(),
        api.PutSetResponse401(:final body) => throw body.toApiException(),
        api.PutSetResponse403(:final body) => throw body.toApiException(),
        api.PutSetResponse413(:final body) => throw body.toApiException(),
        api.PutSetResponse415(:final body) => throw body.toApiException(),
        api.PutSetResponseDefault(:final body) => throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<({SetEntry entry, int? position})> putEntry(
    String setId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    final result = await _api.putSetEntry(
      setId: setId,
      entryId: entryId,
      body: api.WriteSetEntry.fromJson(writeEntry),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutSetEntryResponse200(:final body) => (
          entry: body.toSetEntry(),
          position: body.position,
        ),
        api.PutSetEntryResponse400(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse401(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse403(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse404(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse413(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse415(:final body) => throw body.toApiException(),
        api.PutSetEntryResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<void> deleteEntry(
    String setId,
    String entryId,
  ) async {
    final result = await _api.deleteSetEntry(
      setId: setId,
      entryId: entryId,
    );
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteSetEntryResponse204():
            return;
          case api.DeleteSetEntryResponse404(:final body)
              when body.errorCode == ErrorCode.setNotFound ||
                  body.errorCode == ErrorCode.setEntryNotFound:
            return;
          case api.DeleteSetEntryResponse400(:final body):
            throw body.toApiException();
          case api.DeleteSetEntryResponse401(:final body):
            throw body.toApiException();
          case api.DeleteSetEntryResponse403(:final body):
            throw body.toApiException();
          case api.DeleteSetEntryResponse404(:final body):
            throw body.toApiException();
          case api.DeleteSetEntryResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<ScoreViewSettings> putEntryView(
    String setId,
    String entryId,
    Map<String, Object?> writeView,
  ) async {
    final result = await _api.putSetEntryView(
      setId: setId,
      entryId: entryId,
      body: api.WriteEntryView.fromJson(writeView),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutSetEntryViewResponse200(:final body) =>
          body.toScoreViewSettings(),
        api.PutSetEntryViewResponse400(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse401(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse403(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse404(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse413(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse415(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<void> deleteSet(String setId) async {
    final result = await _api.deleteSet(setId: setId);
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteSetResponse204():
            return;
          case api.DeleteSetResponse404(:final body)
              when body.errorCode == ErrorCode.setNotFound ||
                  body.errorCode == ErrorCode.setEntryNotFound:
            return;
          case api.DeleteSetResponse400(:final body):
            throw body.toApiException();
          case api.DeleteSetResponse401(:final body):
            throw body.toApiException();
          case api.DeleteSetResponse403(:final body):
            throw body.toApiException();
          case api.DeleteSetResponse404(:final body):
            throw body.toApiException();
          case api.DeleteSetResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  @override
  Future<bool> canBeReached() => clientFactory.canBeReached();
}

extension on api.Set {
  ScoreSet toScoreSet() => ScoreSet(
    id: id,
    title: title,
    description: description,
    entries: entries.map((el) => el.toSetEntry()).toList(growable: false),
    sharedWith: sharedWith,
    isOwner: isOwner,
    lastChangedAt: lastChangedAt,
  );
}

extension on api.SetEntry {
  SetEntry toSetEntry() => SetEntry(
    id: id,
    scoreId: scoreIdOf(scoreId),
    description: description,
    transposition: transposition,
    view: view.toScoreViewSettings(),
  );
}

extension on api.EntryView {
  ScoreViewSettings toScoreViewSettings() => ScoreViewSettings(
    transposition: transposition,
    hiddenParts: hiddenParts,
    zoom: zoom,
  );
}
