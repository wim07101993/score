import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:score/features/collections/behaviours/get_collection.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/widgets/exceptions.dart';

@RoutePage()
class const CollectionEntryPage({
  super.key,
  @PathParam('collectionId') required final String collectionId,
  @PathParam('entryId') required final String entryId,
  @QueryParam('isPerforming') final bool? isPerforming,
}) extends StatefulWidget {
  @override
  State<CollectionEntryPage> createState() => _CollectionEntryPageState();
}

class _CollectionEntryPageState extends State<CollectionEntryPage> {
  final settings = GetIt.I<SettingsNotifier>();

  StreamSubscription? scoresSubscription;
  StreamSubscription? collectionsSubscription;

  bool isLoading = true;
  Collection? collection;
  CollectionEntry? entry;
  ScoreWithMusicxml? score;

  @override
  void initState() {
    super.initState();
    initAsync();
  }

  Future<void> initAsync() async {
    final collectionChanges = await GetIt.I.getAsync<CollectionsChanges>();
    if (!mounted) {
      return;
    }
    final scoreChanges = await GetIt.I.getAsync<ScoresChanges>();
    if (!mounted) {
      return;
    }

    collectionsSubscription = collectionChanges.listen(
      (collections) => loadScore(),
    );
    scoresSubscription = scoreChanges.listen((scores) => loadScore());
  }

  Future<void> loadScore() async {
    if (!mounted) {
      return;
    }
    final newCollectionId = widget.collectionId;
    final newEntryId = widget.entryId;

    final currentCollection = this.collection;
    final currentEntry = this.entry;

    final collectionChanged =
        currentCollection == null ||
        currentCollection.id == widget.collectionId;
    final entryChanged =
        collectionChanged ||
        currentEntry == null ||
        currentEntry.id == widget.entryId;

    if (!entryChanged) {
      return;
    }

    Collection? collection;
    CollectionEntry? entry;
    ScoreWithMusicxml? score;

    try {
      collection = !collectionChanged
          ? currentCollection
          : await _getCollection(context, newCollectionId);

      if (collection == null || !mounted) {
        return;
      }

      final entry = collection.entries
          .where((entry) => entry.id == newEntryId)
          .firstOrNull;

      if (entry == null || !mounted) {
        return;
      }

      score = await _getScore(context, entry.scoreId);
    } finally {
      setState(() {
        this.collection = collection;
        this.entry = entry;
        this.score = score;
      });
    }
  }

  Future<void> saveViewSettings(ScoreViewSettings settings) async {
    // TODO implement this
  }

  @override
  void dispose() {
    scoresSubscription?.cancel();
    collectionsSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScoreDetailsScaffold(
      scoreViewSettings: entry?.view,
      saveViewSettings: saveViewSettings,
      isLoading: isLoading,
      score: score,
    );
  }
}

Future<Collection?> _getCollection(
  BuildContext context,
  String collectionId,
) async {
  final result = await GetIt.I<GetCollection>()(collectionId);
  switch (result) {
    case Success(value: final value):
      return value;
    case Failed(reason: final reason):
      if (!context.mounted) {
        return null;
      }
      // TODO handle error correctly
      await showExceptionSnackbar(context, reason);
      return null;
  }
}

Future<ScoreWithMusicxml?> _getScore(
  BuildContext context,
  String scoreId,
) async {
  final result = await GetIt.I<GetScoreWithMusicxml>()(scoreId);
  switch (result) {
    case Success(value: final value):
      return value;
    case Failed(reason: final reason):
      if (!context.mounted) {
        return null;
      }
      // TODO handle error correctly
      await showExceptionSnackbar(context, reason);
      return null;
  }
}
