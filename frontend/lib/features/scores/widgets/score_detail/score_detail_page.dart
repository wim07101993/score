import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/widgets/exceptions.dart';

@RoutePage()
class const ScoreDetailPage({
  super.key,
  @PathParam('scoreId') required final String scoreId,
  @QueryParam('isPerforming') final bool? isPerforming,
}) extends StatefulWidget {
  @override
  State<ScoreDetailPage> createState() => _ScoreDetailPageState();
}

class _ScoreDetailPageState extends State<ScoreDetailPage> {
  final user = GetIt.I<AuthNotifier>();
  final settings = GetIt.I<SettingsNotifier>();

  StreamSubscription? scoresSubscription;

  bool isLoading = true;
  ScoreWithMusicxml? score;

  @override
  void initState() {
    super.initState();
    user.addListener(onUserChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => loadScore());
    WidgetsBinding.instance.addPostFrameCallback((_) => initAsync());
  }

  Future<void> initAsync() async {
    final scoresChanges = await GetIt.I.getAsync<ScoresChanges>();
    if (!mounted) {
      return;
    }
    scoresSubscription = scoresChanges.listen((scores) async {
      if (!mounted) {
        return;
      }

      final newScore = scores
          .where((score) => score.id == widget.scoreId)
          .firstOrNull;

      switch ((newScore, score)) {
        case (null, null):
          // score didn't exist, and still doesn't exist
          return;
        case (null, final ScoreWithMusicxml o):
          // score was removed
          setState(() => score = null);
        case (final Score _, null):
          // score was added
          await loadScore();
        case (final Score n, final ScoreWithMusicxml o):
          // score existed already => check whether it changed
          if (n.lastChangedAt != o.metadata.lastChangedAt) {
            await loadScore();
          }
      }
    });
  }

  @override
  void didUpdateWidget(covariant ScoreDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scoreId != widget.scoreId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => loadScore());
    }
  }

  Future<void> loadScore() async {
    if (user.value == null) {
      return;
    }

    setState(() => isLoading = true);

    try {
      final result = await GetIt.I<GetScoreWithMusicxml>()(widget.scoreId);
      if (!mounted) {
        return;
      }

      switch (result) {
        case Failed(reason: final reason):
          await showExceptionDialog(
            context,
            title: 'Failed to load score',
            message: reason.toString(),
          );

        case Success(value: final score):
          setState(() => this.score = score);
      }
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> onUserChanged() async {
    final user = this.user.value;
    if (user == null || !user.isScoreViewer) {
      setState(() => score = null);
      return;
    }

    if (score == null) {
      await loadScore();
    }
  }

  @override
  void dispose() {
    user.removeListener(loadScore);
    scoresSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScoreDetailsScaffold(
      isLoading: isLoading,
      score: score,
      isPerforming: widget.isPerforming ?? false,
      scoreViewSettings: const ScoreViewSettings.defaultView(),
      saveViewSettings: null,
    );
  }
}
