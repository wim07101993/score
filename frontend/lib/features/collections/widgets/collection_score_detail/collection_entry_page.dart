import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/widgets/sign_in_gate.dart';
import 'package:score/features/collections/behaviours/get_collection.dart';
import 'package:score/features/collections/behaviours/save_collection_entry_view.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/behaviours/mark_score_viewed.dart';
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
}) extends StatefulWidget implements AutoRouteWrapper {
  @override
  Widget wrappedRoute(BuildContext context) =>
      SignInGate(prompt: 'Sign in to open this score.', child: this);

  @override
  State<CollectionEntryPage> createState() => _CollectionEntryPageState();
}

class _CollectionEntryPageState() extends State<CollectionEntryPage> {
  final user = GetIt.I<AuthNotifier>();

  StreamSubscription? collectionsSubscription;
  StreamSubscription? scoresSubscription;

  bool isLoading = true;
  CollectionEntry? entry;
  ScoreWithMusicxml? score;

  @override
  void initState() {
    super.initState();
    user.addListener(onUserChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => loadEntry());
    WidgetsBinding.instance.addPostFrameCallback((_) => initAsync());
  }

  Future<void> initAsync() async {
    final collectionsChanges = await GetIt.I.getAsync<CollectionsChanges>();
    final scoresChanges = await GetIt.I.getAsync<ScoresChanges>();
    if (!mounted) {
      return;
    }

    collectionsSubscription = collectionsChanges.listen((collections) async {
      if (!mounted) {
        return;
      }

      final collection = collections
          .where((collection) => collection.id == widget.collectionId)
          .firstOrNull;
      await takeEntryFrom(collection);
    });

    scoresSubscription = scoresChanges.listen((scores) async {
      final scoreId = entry?.scoreId;
      if (!mounted || scoreId == null) {
        return;
      }

      final newScore = scores.where((score) => score.id == scoreId).firstOrNull;

      switch ((newScore, score)) {
        case (null, null):
          return;
        case (null, ScoreWithMusicxml()):
          setState(() => score = null);
        case (Score(), null):
          await loadScore();
        case (final Score current, final ScoreWithMusicxml loaded):
          if (current.lastChangedAt != loaded.metadata.lastChangedAt) {
            await loadScore();
          }
      }
    });
  }

  @override
  void didUpdateWidget(covariant CollectionEntryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collectionId != widget.collectionId ||
        oldWidget.entryId != widget.entryId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => loadEntry());
    }
  }

  Future<void> loadEntry() async {
    try {
      if (!mounted || user.value == null) {
        return;
      }

      setState(() => isLoading = true);

      final result = await GetIt.I<GetCollection>()(widget.collectionId);
      if (!mounted) {
        return;
      }

      switch (result) {
        case Failed(:final reason):
          await showExceptionDialog(
            context,
            title: 'Failed to load collection',
            message: reason.toString(),
          );

        case Success(value: final collection):
          await takeEntryFrom(collection);
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> takeEntryFrom(Collection? collection) async {
    final newEntry = collection?.entries
        .where((entry) => entry.id == widget.entryId)
        .firstOrNull;
    final hasEntryScore = score?.metadata.id == newEntry?.scoreId;

    setState(() {
      entry = newEntry;
      if (!hasEntryScore) {
        score = null;
      }
    });

    if (!hasEntryScore) {
      await loadScore();
    }
  }

  Future<void> loadScore() async {
    try {
      final scoreId = entry?.scoreId;
      if (!mounted || user.value == null || scoreId == null) {
        return;
      }

      setState(() => isLoading = true);

      final result = await GetIt.I<GetScoreWithMusicxml>()(scoreId);
      if (!mounted || entry?.scoreId != scoreId) {
        return;
      }

      switch (result) {
        case Failed(:final reason):
          await showExceptionDialog(
            context,
            title: 'Failed to load score',
            message: reason.toString(),
          );

        case Success(value: final score):
          setState(() => this.score = score);
          if (score != null) {
            unawaited(
              Future(() => GetIt.I<MarkScoreViewed>()(score.metadata.id)),
            );
          }
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> onUserChanged() async {
    final user = this.user.value;
    if (user == null || !user.isScoreViewer) {
      setState(() => score = null);
      return;
    }

    if (score == null) {
      await loadEntry();
    }
  }

  Future<void> saveViewSettings(ScoreViewSettings onScreen) async {
    final entry = this.entry;
    if (entry == null || entry.scoreId != score?.metadata.id) {
      return;
    }

    final transposition = onScreen.transposition == entry.combinedTransposition
        ? entry.view.transposition
        : (onScreen.transposition - entry.transposition).clamp(
            ScoreViewSettings.minTransposition,
            ScoreViewSettings.maxTransposition,
          );
    final result = await GetIt.I<SaveCollectionEntryView>()(
      SaveCollectionEntryViewParams(
        collectionId: widget.collectionId,
        entryId: entry.id,
        transposition: transposition,
        hiddenParts: onScreen.hiddenParts,
        zoom: onScreen.zoom,
      ),
    );
    if (result case Failed(:final reason) when mounted) {
      await showExceptionSnackbar(context, reason);
    }
  }

  @override
  void dispose() {
    user.removeListener(onUserChanged);
    collectionsSubscription?.cancel();
    scoresSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = this.entry;
    final titleInCollection = entry?.title.trim() ?? '';
    return ScoreDetailsScaffold(
      isLoading: isLoading,
      score: score,
      scoreViewSettings: entry == null
          ? const ScoreViewSettings.defaultView()
          : ScoreViewSettings(
              transposition: entry.combinedTransposition,
              hiddenParts: entry.view.hiddenParts,
              zoom: entry.view.zoom,
            ),
      title: titleInCollection.isEmpty ? null : titleInCollection,
      saveViewSettings: entry == null ? null : saveViewSettings,
      notFoundBuilder: (context) => entry == null
          ? const ScoreNotFound(message: 'This piece is no longer in there.')
          : const ScoreNotFound(),
      isPerforming: widget.isPerforming ?? false,
      onPerformingChanged: (isPerforming) => context.router.navigate(
        CollectionEntryRoute(
          collectionId: widget.collectionId,
          entryId: widget.entryId,
          isPerforming: isPerforming ? true : null,
        ),
      ),
    );
  }
}
