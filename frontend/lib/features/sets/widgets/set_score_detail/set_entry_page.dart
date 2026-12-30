import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/widgets/sign_in_gate.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/playback/score_player.dart';
import 'package:score/features/playback/widgets/playback_buttons.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/behaviours/mark_score_viewed.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/side_bar_button.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_in_button.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_out_button.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:score/features/scores/widgets/score_detail/score_not_found.dart';
import 'package:score/features/sets/behaviours/get_score_snapshot.dart';
import 'package:score/features/sets/behaviours/get_set.dart';
import 'package:score/features/sets/behaviours/get_set_entry_score.dart';
import 'package:score/features/sets/behaviours/save_set_entry_view.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/behaviours/update_set_entry_score.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/features/sets/widgets/set_score_detail/entry_annotations_autosave.dart';
import 'package:score/features/sets/widgets/set_score_detail/eraser_button.dart';
import 'package:score/features/sets/widgets/set_score_detail/paper_entry_body.dart';
import 'package:score/features/sets/widgets/set_score_detail/pencil_color_button.dart';
import 'package:score/features/sets/widgets/set_score_detail/set_context.dart';
import 'package:score/features/sets/widgets/set_score_detail/set_way_through.dart';
import 'package:score/features/sets/widgets/set_score_detail/stand_title.dart';
import 'package:score/features/sets/widgets/set_score_detail/start_drawing_button.dart';
import 'package:score/features/sets/widgets/set_score_detail/stop_drawing_button.dart';
import 'package:score/features/sets/widgets/set_score_detail/undo_stroke_button.dart';
import 'package:score/features/settings/behaviours/set_pencil_color.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/router.dart';
import 'package:score/widgets/exceptions.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

@RoutePage()
class const SetEntryPage({
  super.key,
  @PathParam('setId') required final String setId,
  @PathParam('entryId') required final String entryId,
  @QueryParam('isPerforming') final bool? isPerforming,
}) extends StatefulWidget implements AutoRouteWrapper {
  @override
  Widget wrappedRoute(BuildContext context) =>
      SignInGate(prompt: 'Sign in to open this score.', child: this);

  @override
  State<SetEntryPage> createState() => _SetEntryPageState();
}

class _SetEntryPageState() extends State<SetEntryPage> {
  final user = GetIt.I<AuthNotifier>();

  StreamSubscription? setsSubscription;
  StreamSubscription? scoresSubscription;

  bool isLoading = true;
  SetContext? setContext;
  ScoreWithMusicxml? score;

  /// Which version of the score [score] was asked for as.
  String? scoreDigest;
  EntryAnnotationsAutosave? annotationsAutosave;

  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    user.addListener(onUserChanged);
    lifecycle = AppLifecycleListener(
      onHide: () => annotationsAutosave?.flush(),
      onPause: () => annotationsAutosave?.flush(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => loadEntry());
    WidgetsBinding.instance.addPostFrameCallback((_) => initAsync());
  }

  Future<void> initAsync() async {
    final setsChanges = await GetIt.I.getAsync<SetChanges>();
    final scoresChanges = await GetIt.I.getAsync<ScoresChanges>();
    if (!mounted) {
      return;
    }

    setsSubscription = setsChanges.listen((sets) async {
      if (!mounted) {
        return;
      }

      final set = sets.where((set) => set.id == widget.setId).firstOrNull;
      await takeEntryFrom(set);
    });

    scoresSubscription = scoresChanges.listen((scores) async {
      final scoreId = setContext?.entry.scoreId;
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
            // The set plays the version it had, and only the server knows that
            // there is a newer one by now.
            unawaited(Future(() => GetIt.I<SyncSets>()()));
            await loadScore();
          }
      }
    });
  }

  @override
  void didUpdateWidget(covariant SetEntryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.setId != widget.setId ||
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

      final result = await GetIt.I<GetSet>()(widget.setId);
      if (!mounted) {
        return;
      }

      switch (result) {
        case Failed(:final reason):
          await showExceptionDialog(
            context,
            title: 'Failed to load set',
            message: reason.toString(),
          );

        case Success(value: final set):
          await takeEntryFrom(set);
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> takeEntryFrom(ScoreSet? set) async {
    final index =
        set?.entries.indexWhere((entry) => entry.id == widget.entryId) ?? -1;
    final newSetContext = set == null || index < 0
        ? null
        : SetContext(set: set, index: index);
    final hasEntryScore = score?.metadata.id == newSetContext?.entry.scoreId;

    takeAnnotationsOf(newSetContext?.entry);
    setState(() {
      setContext = newSetContext;
      if (!hasEntryScore) {
        score = null;
      }
    });

    if (!hasEntryScore || scoreDigest != newSetContext?.entry.scoreDigest) {
      await loadScore();
    }
  }

  void takeAnnotationsOf(SetEntry? entry) {
    final autosave = annotationsAutosave;
    if (entry != null &&
        autosave != null &&
        autosave.entryId == entry.id &&
        autosave.scoreId == entry.scoreId) {
      autosave.takeStored(entry.strokes);
      return;
    }
    autosave?.dispose();
    annotationsAutosave = entry?.scoreId == null
        ? null
        : EntryAnnotationsAutosave(
            setId: widget.setId,
            entry: entry!,
            onFailed: (reason) {
              if (mounted) {
                unawaited(showExceptionSnackbar(context, reason));
              }
            },
          );
  }

  Future<void> loadScore() async {
    try {
      final entry = setContext?.entry;
      if (!mounted || user.value == null || entry?.scoreId == null) {
        return;
      }

      setState(() => isLoading = true);

      final result = await GetIt.I<GetSetEntryScore>()(
        GetScoreSnapshotParams(setId: widget.setId, entry: entry!),
      );
      final current = setContext?.entry;
      if (!mounted ||
          current?.scoreId != entry.scoreId ||
          current?.scoreDigest != entry.scoreDigest) {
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
          setState(() {
            this.score = score;
            scoreDigest = entry.scoreDigest;
          });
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

  Future<void> updateScore() async {
    final result = await GetIt.I<UpdateSetEntryScore>()(
      UpdateSetEntryScoreParams(setId: widget.setId, entryId: widget.entryId),
    );
    if (result case Failed(:final reason) when mounted) {
      await showExceptionSnackbar(context, reason);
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
    final setContext = this.setContext;
    if (setContext == null || setContext.entry.scoreId != score?.metadata.id) {
      return;
    }

    final entry = setContext.entry;
    final transposition = onScreen.transposition == entry.combinedTransposition
        ? entry.view.transposition
        : (onScreen.transposition - entry.transposition).clamp(
            ScoreViewSettings.minTransposition,
            ScoreViewSettings.maxTransposition,
          );
    final result = await GetIt.I<SaveSetEntryView>()(
      SaveSetEntryViewParams(
        setId: widget.setId,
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
    setsSubscription?.cancel();
    scoresSubscription?.cancel();
    lifecycle.dispose();
    annotationsAutosave?.dispose();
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
          : ScoreViewSettings(
              transposition: setContext.entry.combinedTransposition,
              hiddenParts: setContext.entry.view.hiddenParts,
              zoom: setContext.entry.view.zoom,
            ),
      saveViewSettings: setContext == null ? null : saveViewSettings,
      annotations: annotationsAutosave?.annotations,
      onUpdate:
          setContext != null &&
              setContext.set.isOwner &&
              setContext.entry.hasNewerScore
          ? updateScore
          : null,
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
    BuildContext context, {
    required double toolbarHeight,
    required ScoreWithMusicxml? score,
    required ScoreController? scoreController,
    required ScorePlayer? player,
    required bool isPerforming,
    required bool isSidebarOpen,
    required VoidCallback openSidebar,
    required VoidCallback closeSidebar,
  }) {
    final setContext = this.setContext;
    final annotations = annotationsAutosave?.annotations;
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
          : ListenableBuilder(
              listenable: Listenable.merge([annotations]),
              // The pencils take the room of the way to the other songs.
              builder: (context, _) =>
                  isNarrow(context) && (annotations?.isDrawing ?? false)
                  ? Text(title, overflow: TextOverflow.ellipsis)
                  : StandTitle(
                      title: title,
                      way: setWayThrough(
                        context: setContext,
                        performing: isPerforming,
                      ),
                      onGo: (route) => context.router.replace(route),
                    ),
            ),
      actions: scoreController != null
          ? [
              actions(
                context,
                scoreController: scoreController,
                player: player,
                isSidebarOpen: isSidebarOpen,
                openSidebar: openSidebar,
                closeSidebar: closeSidebar,
              ),
            ]
          : const [],
    );
  }

  bool isNarrow(BuildContext context) =>
      MediaQuery.sizeOf(context).width < SheetController.minPageWindowWidth;

  Widget actions(
    BuildContext context, {
    required ScoreController scoreController,
    required ScorePlayer? player,
    required bool isSidebarOpen,
    required VoidCallback openSidebar,
    required VoidCallback closeSidebar,
  }) {
    final annotations = annotationsAutosave?.annotations;
    // On a phone the bar has no room for a fourth button next to the title, and
    // there the music is pinched.
    final isPhone = ScoreDetailsScaffold.isPhone(context);
    return ListenableBuilder(
      listenable: Listenable.merge([annotations, player]),
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: annotations != null && annotations.isDrawing
            ? [
                PencilColorButton(
                  selected: annotations.color,
                  onSelected: (color) {
                    annotations.pickColor(color);
                    unawaited(
                      Future(() => GetIt.I<SetPencilColor>()(color)),
                    );
                  },
                ),
                UndoStrokeButton(
                  onPressed: annotations.canUndo ? annotations.undo : null,
                ),
                EraserButton(
                  isErasing: annotations.isErasing,
                  onPressed: annotations.toggleEraser,
                ),
                StopDrawingButton(onPressed: annotations.stopDrawing),
              ]
            : [
                // Stopping takes its place on a phone.
                if (annotations != null &&
                    !(isPhone && (player?.value.isUnderway ?? false)))
                  StartDrawingButton(
                    onPressed: () {
                      // On a narrow screen it covers the music.
                      closeSidebar();
                      annotations.startDrawing(
                        color: GetIt.I<SettingsNotifier>().value.pencilColor,
                      );
                    },
                  ),
                if (player != null) PlaybackButtons(player: player),
                if (!isPhone) ...[
                  ZoomOutButton(onPressed: scoreController.zoomOut),
                  ZoomInButton(onPressed: scoreController.zoomIn),
                ],
                SideBarButton(
                  open: isSidebarOpen,
                  onPressed: isSidebarOpen ? closeSidebar : openSidebar,
                ),
              ],
      ),
    );
  }
}
