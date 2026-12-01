import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:score/features/collections/behaviours/get_collection.dart';
import 'package:score/features/collections/behaviours/save_collection_entry_view.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/collections/widgets/collection_score_detail/collection_entry_reading.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/debouncer.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:score/features/scores/widgets/score_detail/score_not_found.dart';
import 'package:score/router.dart';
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
  late final saveScoreViewSettingsDebouncer = Debouncer<ScoreViewSettings>(
    saveViewSettings,
  );
  StreamSubscription? collectionsSubscription;
  StreamSubscription? scoresSubscription;

  bool isLoading = true;
  CollectionEntry? entry;
  ScoreWithMusicxml? score;

  @override
  void initState() {
    super.initState();
    unawaited(initAsync());
  }

  Future<void> initAsync() async {
    final collection = await _getCollection(context, widget.collectionId);
    if (!mounted) {
      return;
    }
    await loadEntryFromCollection(collection);

    final collectionChanges = await GetIt.I.getAsync<CollectionsChanges>();
    final scoreChanges = await GetIt.I.getAsync<ScoresChanges>();
    // SaveCollectionEntryView will be required later on, ensure it can be resolved sync by then
    await GetIt.I.getAsync<SaveCollectionEntryView>();
    if (!mounted) {
      return;
    }
    collectionsSubscription = collectionChanges.listen(
      (collections) => loadEntryFromCollection(
        collections
            .where((collection) => collection.id == widget.collectionId)
            .firstOrNull,
      ),
    );
    scoresSubscription = scoreChanges.listen(onScoresChanged);
  }

  Future<void> onScoresChanged(List<Score> scores) async {
    final scoreId = entry?.scoreId ?? score?.metadata.id;
    if (!mounted || scoreId == null) {
      return;
    }
    final current = scores.where((score) => score.id == scoreId).firstOrNull;
    final loaded = score;
    if (current == null) {
      if (loaded != null) {
        setState(() => score = null);
      }
      return;
    }
    if (loaded == null ||
        current.lastChangedAt != loaded.metadata.lastChangedAt) {
      await loadScore(scoreId);
    }
  }

  Future<void> loadEntryFromCollection(Collection? collection) async {
    if (!mounted) {
      return;
    }
    final entry = collection?.entries
        .where((entry) => entry.id == widget.entryId)
        .firstOrNull;
    setState(() => this.entry = entry);

    if (entry == null || entry.scoreId == score?.metadata.id) {
      setState(() => isLoading = false);
      return;
    }
    await loadScore(entry.scoreId);
  }

  Future<void> loadScore(String scoreId) async {
    setState(() => isLoading = true);
    final score = await _getScore(context, scoreId);
    final entry = this.entry;
    if (!mounted || (entry != null && entry.scoreId != scoreId)) {
      return;
    }
    setState(() {
      this.score = score;
      isLoading = false;
    });
  }

  Future<void> saveViewSettings(ScoreViewSettings onScreen) async {
    final entry = this.entry;
    if (entry == null || entry.scoreId != score?.metadata.id) {
      return;
    }

    // if what is on screen is equal to what the combined saved setting,
    // we nothing changed so we need to save the original personal transposition
    // (clamp makes things wierd otherwise)
    final personalTransposition =
        onScreen.transposition == entry.combinedTransposition
        ? entry.view.transposition
        : (onScreen.transposition - entry.transposition).clamp(
            ScoreViewSettings.minTransposition,
            ScoreViewSettings.maxTransposition,
          );

    final result = await GetIt.I<SaveCollectionEntryView>()(
      SaveCollectionEntryViewParams(
        collectionId: widget.collectionId,
        entryId: entry.id,
        transposition: personalTransposition,
        hiddenParts: onScreen.hiddenParts,
        zoom: onScreen.zoom,
      ),
    );
    if (!mounted) {
      return;
    }
    if (result case Failed(reason: final reason)) {
      // TODO: proper error handling
      await showExceptionSnackbar(context, reason);
    }
  }

  @override
  void dispose() {
    scoresSubscription?.cancel();
    collectionsSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = this.entry;
    return ScoreDetailsScaffold(
      isLoading: isLoading,
      score: score,
      isPerforming: widget.isPerforming ?? false,
      onPerformingChanged: (isPerforming) => context.router.navigate(
        CollectionEntryRoute(
          collectionId: widget.collectionId,
          entryId: widget.entryId,
          isPerforming: isPerforming ? true : null,
        ),
      ),
      scoreViewSettings: entry == null
          ? const ScoreViewSettings.defaultView()
          : CollectionEntryReading(entry: entry).onScreen,
      saveViewSettings: entry == null ? null : saveViewSettings,
      notFoundBuilder: (context) => entry == null
          ? const ScoreNotFound(message: 'This piece is no longer in there.')
          : const ScoreNotFound(),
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
      if (context.mounted) {
        await showExceptionSnackbar(context, reason);
      }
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
      if (context.mounted) {
        await showExceptionSnackbar(context, reason);
      }
      return null;
  }
}
