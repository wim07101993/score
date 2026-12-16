import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/behaviours/mark_score_viewed.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:score/router.dart';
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

class _ScoreDetailPageState() extends State<ScoreDetailPage> {
  final user = GetIt.I<AuthNotifier>();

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
  void didUpdateWidget(covariant ScoreDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scoreId != widget.scoreId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => loadScore());
    }
  }

  Future<void> loadScore() async {
    try {
      if (!mounted || user.value == null) {
        return;
      }

      // A score that is on screen already is opened again when it changes —
      // corrected here or elsewhere — and stays readable while that happens,
      // rather than being covered up for the moment it takes.
      setState(() => isLoading = score?.metadata.id != widget.scoreId);

      final result = await GetIt.I<GetScoreWithMusicxml>()(widget.scoreId);
      if (!mounted) {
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
      await loadScore();
    }
  }

  @override
  void dispose() {
    user.removeListener(onUserChanged);
    scoresSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScoreDetailsScaffold(
      isLoading: isLoading,
      score: score,
      isPerforming: widget.isPerforming ?? false,
      onPerformingChanged: (isPerforming) => context.router.navigate(
        ScoreDetailRoute(
          scoreId: widget.scoreId,
          isPerforming: isPerforming ? true : null,
        ),
      ),
    );
  }
}
