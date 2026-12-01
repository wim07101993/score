import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/side_bar_button.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_in_button.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_out_button.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:score/features/scores/widgets/score_detail/score_not_found.dart';
import 'package:score/features/sets/behaviours/get_set.dart';
import 'package:score/features/sets/behaviours/save_set_entry_view.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/features/sets/widgets/set_score_detail/paper_entry_body.dart';
import 'package:score/features/sets/widgets/set_score_detail/set_context.dart';
import 'package:score/features/sets/widgets/set_score_detail/set_entry_reading.dart';
import 'package:score/features/sets/widgets/set_score_detail/set_way_through.dart';
import 'package:score/features/sets/widgets/set_score_detail/stand_title.dart';
import 'package:score/router.dart';
import 'package:score/widgets/exceptions.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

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
  StreamSubscription? setsSubscription;
  StreamSubscription? scoresSubscription;

  bool isLoading = true;
  SetContext? setContext;
  ScoreWithMusicxml? score;

  @override
  void initState() {
    super.initState();
    unawaited(initAsync());
  }

  Future<void> initAsync() async {
    final set = await _getSet(context, widget.setId);
    if (!mounted) {
      return;
    }
    await takeSet(set);

    final setChanges = await GetIt.I.getAsync<SetChanges>();
    final scoreChanges = await GetIt.I.getAsync<ScoresChanges>();
    if (!mounted) {
      return;
    }
    setsSubscription = setChanges.listen(
      (sets) =>
          takeSet(sets.where((set) => set.id == widget.setId).firstOrNull),
    );
    scoresSubscription = scoreChanges.listen(takeScores);
  }

  Future<void> takeSet(ScoreSet? set) async {
    if (!mounted) {
      return;
    }
    final index =
        set?.entries.indexWhere((entry) => entry.id == widget.entryId) ?? -1;
    final setContext = set == null || index < 0
        ? null
        : SetContext(set: set, index: index);
    setState(() => this.setContext = setContext);

    if (setContext == null || setContext.entry.scoreId == score?.metadata.id) {
      setState(() => isLoading = false);
      return;
    }
    await loadScore(setContext.entry.scoreId);
  }

  Future<void> takeScores(List<Score> scores) async {
    final scoreId = setContext?.entry.scoreId ?? score?.metadata.id;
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

  Future<void> loadScore(String? scoreId) async {
    if (scoreId == null) {
      setState(() {
        score = null;
        isLoading = false;
      });
      return;
    }

    setState(() => isLoading = true);
    final loaded = await _getScore(context, scoreId);
    final setContext = this.setContext;
    if (!mounted ||
        (setContext != null && setContext.entry.scoreId != scoreId)) {
      return;
    }
    setState(() {
      score = loaded;
      isLoading = false;
    });
  }

  Future<void> saveViewSettings(ScoreViewSettings onScreen) async {
    final setContext = this.setContext;
    final scoreId = score?.metadata.id;
    if (setContext == null || setContext.entry.scoreId != scoreId) {
      return;
    }
    final toSave = SetEntryReading(entry: setContext.entry).toSave(onScreen);
    final result = await GetIt.I<SaveSetEntryView>()(
      SaveSetEntryViewParams(
        setId: setContext.set.id,
        entryId: setContext.entry.id,
        transposition: toSave.transposition,
        hiddenParts: toSave.hiddenParts,
        zoom: toSave.zoom,
      ),
    );
    if (result case Failed(reason: final reason) when mounted) {
      await showExceptionSnackbar(context, reason);
    }
  }

  @override
  void dispose() {
    scoresSubscription?.cancel();
    setsSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final setContext = this.setContext;
    return ScoreDetailsScaffold(
      isLoading: isLoading,
      score: score,
      isPerforming: widget.isPerforming ?? false,
      onPerformingChanged: (isPerforming) => context.router.navigate(
        SetEntryRoute(
          setId: widget.setId,
          entryId: widget.entryId,
          isPerforming: isPerforming ? true : null,
        ),
      ),
      scoreViewSettings: setContext == null
          ? const ScoreViewSettings.defaultView()
          : SetEntryReading(entry: setContext.entry).onScreen,
      saveViewSettings: setContext == null ? null : saveViewSettings,
      appBarBuilder: appBar,
      notFoundBuilder: (context) => switch (setContext?.entry) {
        null => const PaperEntryBody(note: 'This song is no longer in there.'),
        SetEntry(scoreId: null) => const PaperEntryBody(
          note: 'This one is played from paper.',
        ),
        _ => const ScoreNotFound(),
      },
    );
  }

  PreferredSizeWidget appBar(
    BuildContext context,
    double toolbarHeight,
    ScoreWithMusicxml? score,
    ScoreController? scoreController,
    bool isPerforming,
    bool isSidebarOpen,
    VoidCallback openSidebar,
    VoidCallback closeSidebar,
  ) {
    final setContext = this.setContext;
    final paperName = setContext?.entry.description.trim() ?? '';
    final title =
        score?.metadata.title ??
        switch (setContext?.entry) {
          SetEntry(scoreId: null) when paperName.isNotEmpty => paperName,
          SetEntry(scoreId: null) => 'Played from paper',
          _ => '',
        };
    return AppBar(
      toolbarHeight: toolbarHeight,
      titleSpacing: setContext == null ? null : 0,
      centerTitle: setContext != null,
      title: setContext == null
          ? Text(title, overflow: TextOverflow.ellipsis)
          : StandTitle(
              title: title,
              way: setWayThrough(
                context: setContext,
                performing: isPerforming,
              ),
              onGo: (route) => context.router.replace(route),
            ),
      actions: scoreController != null
          ? [
              ZoomOutButton(onPressed: scoreController.zoomOut),
              ZoomInButton(onPressed: scoreController.zoomIn),
              SideBarButton(
                open: isSidebarOpen,
                onPressed: isSidebarOpen ? closeSidebar : openSidebar,
              ),
            ]
          : const [],
    );
  }
}

Future<ScoreSet?> _getSet(
  BuildContext context,
  String setId,
) async {
  final result = await GetIt.I<GetSet>()(setId);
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
