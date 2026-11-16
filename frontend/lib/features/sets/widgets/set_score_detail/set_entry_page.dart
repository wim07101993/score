import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:score/features/sets/behaviours/get_set.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/widgets/exceptions.dart';

@RoutePage()
class const SetEntryPage({
  super.key,
  @PathParam('setId') required final String setId,
  @PathParam('entryId') required final String entryId,
  @QueryParam('isPerforming') final bool? isPerforming,
}) extends StatefulWidget {
  @override
  State<SetEntryPage> createState() => _SetEntryPageState();
}

class _SetEntryPageState extends State<SetEntryPage> {
  final settings = GetIt.I<SettingsNotifier>();

  StreamSubscription? scoresSubscription;
  StreamSubscription? setsSubscription;

  bool isLoading = true;
  ScoreSet? set;
  SetEntry? entry;
  ScoreWithMusicxml? score;

  @override
  void initState() {
    super.initState();
    initAsync();
  }

  Future<void> initAsync() async {
    final setChanges = await GetIt.I.getAsync<SetChanges>();
    if (!mounted) {
      return;
    }
    final scoreChanges = await GetIt.I.getAsync<ScoresChanges>();
    if (!mounted) {
      return;
    }

    setsSubscription = setChanges.listen(
      (set) => loadScore(),
    );
    scoresSubscription = scoreChanges.listen((scores) => loadScore());
  }

  Future<void> loadScore() async {
    if (!mounted) {
      return;
    }
    final newSetId = widget.setId;
    final newEntryId = widget.entryId;

    final currentSet = this.set;
    final currentEntry = this.entry;

    final setChanged = currentSet == null || currentSet.id == widget.setId;
    final entryChanged =
        setChanged || currentEntry == null || currentEntry.id == widget.entryId;

    if (!entryChanged) {
      return;
    }

    ScoreSet? set;
    SetEntry? entry;
    ScoreWithMusicxml? score;

    try {
      set = !setChanged ? currentSet : await _getSet(context, newSetId);

      if (set == null || !mounted) {
        return;
      }

      final entry = set.entries
          .where((entry) => entry.id == newEntryId)
          .firstOrNull;

      if (entry == null || !mounted) {
        return;
      }

      final newScoreId = entry.scoreId;
      if (newScoreId == null) {
        return;
      }

      score = await _getScore(context, newScoreId);
    } finally {
      setState(() {
        this.set = set;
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
    setsSubscription?.cancel();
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

Future<ScoreSet?> _getSet(
  BuildContext context,
  String collectionId,
) async {
  final result = await GetIt.I<GetSet>()(collectionId);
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
