import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/unsent_annotations.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/record_store.dart';
import 'package:sembast/sembast.dart';

/// The sets on the device, and what was drawn on them that the server has not
/// heard of yet.
///
/// Whatever is written of a set, such as what a sync brings, is written with
/// the unsent strokes on it: what a player drew does not go off the screen
/// because the server does not know it.
class SetsDatabase({
  required super.client,
}) extends SembastStore<ScoreSet> implements SyncEntityDatabase<ScoreSet> {
  this
    : super(
        storeName: 'sets',
        fromJson: ScoreSet.fromJson,
        toJson: (value) => value.toJson(),
        idOf: (value) => value.id,
        idFieldKey: ScoreSet.idFieldKey,
      );

  /// By the entry it is about.
  final _unsent = stringMapStoreFactory.store('unsent_annotations');

  @override
  Future<void> put(ScoreSet value) => putAll([value]);

  @override
  Future<void> putAll(List<ScoreSet> values) async {
    if (values.isEmpty) {
      return;
    }
    await client.transaction((transaction) async {
      for (final set in values) {
        await _putWithUnsent(transaction, set);
      }
    });
  }

  @override
  Future<void> update(
    String id,
    ScoreSet Function(ScoreSet? existing) change,
  ) => client.transaction((transaction) async {
    final json = await store.record(id).get(transaction);
    await _putWithUnsent(
      transaction,
      change(json == null ? null : fromJson(json)),
    );
  });

  @override
  Future<ScoreSet?> updateExisting(
    String id,
    ScoreSet Function(ScoreSet existing) change,
  ) => client.transaction((transaction) async {
    final json = await store.record(id).get(transaction);
    return json == null
        ? null
        : await _putWithUnsent(transaction, change(fromJson(json)));
  });

  @override
  Future<void> clear() => client.transaction((transaction) async {
    await store.delete(transaction);
    await _unsent.delete(transaction);
  });

  Future<List<UnsentAnnotations>> getUnsentAnnotations() async => [
    for (final record in await _unsent.find(client))
      UnsentAnnotations.fromJson(record.value),
  ];

  Future<UnsentAnnotations?> getUnsentAnnotationsOf(String entryId) async {
    final json = await _unsent.record(entryId).get(client);
    return json == null ? null : UnsentAnnotations.fromJson(json);
  }

  /// Keeps [drawn] on its entry, and to be sent.
  Future<void> addUnsentAnnotations(UnsentAnnotations drawn) =>
      client.transaction((transaction) async {
        final record = _unsent.record(drawn.entryId);
        final json = await record.get(transaction);
        final before = json == null ? null : UnsentAnnotations.fromJson(json);
        final unsent = before == null || before.scoreId != drawn.scoreId
            ? drawn
            : before.followedBy(drawn);
        await record.put(transaction, unsent.toJson());

        final set = await store.record(drawn.setId).get(transaction);
        if (set != null) {
          await _putWithUnsent(transaction, fromJson(set));
        }
      });

  /// Forgets that [sent] was to be sent, and keeps what the server has now.
  /// When more was drawn while it was under way, all of it is sent again.
  Future<void> settleAnnotations(
    UnsentAnnotations sent, {
    required List<Stroke> onServer,
  }) => client.transaction((transaction) async {
    final record = _unsent.record(sent.entryId);
    final json = await record.get(transaction);
    if (json != null && UnsentAnnotations.fromJson(json) == sent) {
      await record.delete(transaction);
    }
    final setJson = await store.record(sent.setId).get(transaction);
    if (setJson == null) {
      return;
    }
    final set = fromJson(setJson);
    await _putWithUnsent(
      transaction,
      set.copyWith(
        entries: [
          for (final entry in set.entries)
            if (entry.id == sent.entryId && entry.scoreId == sent.scoreId)
              entry.copyWith(strokes: onServer)
            else
              entry,
        ],
      ),
    );
  });

  Future<void> removeUnsentAnnotationsOf(String entryId) =>
      _unsent.record(entryId).delete(client);

  Future<ScoreSet> _putWithUnsent(Transaction transaction, ScoreSet set) async {
    final stored = await _unsent
        .records([for (final entry in set.entries) entry.id])
        .get(transaction);
    final entries = [
      for (final (i, entry) in set.entries.indexed)
        switch (stored[i]) {
          null => entry,
          final json => switch (UnsentAnnotations.fromJson(json)) {
            final unsent when unsent.scoreId == entry.scoreId => entry.copyWith(
              strokes: unsent.applyTo(entry.strokes),
            ),
            _ => entry,
          },
        },
    ];
    final updated = set.copyWith(entries: entries);
    await store.record(set.id).put(transaction, toJson(updated));
    return updated;
  }
}
