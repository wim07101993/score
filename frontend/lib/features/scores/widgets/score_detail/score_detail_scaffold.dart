import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/annotations/annotations_controller.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/playback/score_player.dart';
import 'package:score/features/playback/widgets/playback_buttons.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/debouncer.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/score_controller_extensions.dart';
import 'package:score/features/scores/widgets/favourite_score_button.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/side_bar_button.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_in_button.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_out_button.dart';
import 'package:score/features/scores/widgets/score_detail/score_about.dart';
import 'package:score/features/scores/widgets/score_detail/score_not_found.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/widgets/keep_screen_on.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

typedef ScoreDetailAppBarBuilder = PreferredSizeWidget Function(
  BuildContext context, {
  required double toolbarHeight,
  required ScoreWithMusicxml? score,
  required ScoreController? scoreController,

  /// Plays the score, where playback is turned on.
  required ScorePlayer? player,
  required bool isPerforming,
  required bool isSidebarOpen,
  required VoidCallback openSidebar,
  required VoidCallback closeSidebar,
});

typedef ScoreDetailBodyBuilder = Widget Function(
  BuildContext context, {
  required ScoreWithMusicxml score,
  required SheetController scoreController,
  required AnnotationsController? annotations,
  required bool isSidebarOpen,
  required bool keptAsYourReading,
  required VoidCallback startPerforming,
  required VoidCallback stopPerforming,
  required VoidCallback? delete,
  required VoidCallback? update,
});

class const ScoreDetailsScaffold({
  required final bool isLoading,
  required final ScoreWithMusicxml? score,
  final ScoreViewSettings scoreViewSettings =
      const ScoreViewSettings.defaultView(),
  final Future<void> Function(ScoreViewSettings)? saveViewSettings,

  /// What is pencilled on the score, where it can be drawn on.
  final AnnotationsController? annotations,

  /// What the default app bar calls the score, when that is not its own title.
  final String? title,
  final ScoreDetailAppBarBuilder? appBarBuilder,
  final Widget Function(BuildContext context)? notFoundBuilder,
  final ScoreDetailBodyBuilder? bodyBuilder,
  required final bool isPerforming,
  required final void Function(bool isPerforming) onPerformingChanged,

  /// Deleting the score, offered to editors next to replacing it. Only the
  /// page of the score itself gives it.
  final VoidCallback? onDelete,

  /// Playing the newest version of the score, where an older one is played.
  final VoidCallback? onUpdate,
  super.key,
}) extends StatefulWidget {
  static ScoreDetailBodyBuilder defaultBodyBuilder =
      (
        BuildContext context, {
        required ScoreWithMusicxml score,
        required SheetController scoreController,
        required AnnotationsController? annotations,
        required bool isSidebarOpen,
        required bool keptAsYourReading,
        required VoidCallback startPerforming,
        required VoidCallback stopPerforming,
        required VoidCallback? delete,
        required VoidCallback? update,
      }) {
        return ScoreDetailBody(
          score: score,
          viewController: scoreController,
          annotations: annotations,
          startPerforming: startPerforming,
          stopPerforming: stopPerforming,
          isSidebarOpen: isSidebarOpen,
          keptAsYourReading: keptAsYourReading,
          delete: delete,
          update: update,
        );
      };

  static ScoreDetailAppBarBuilder defaultAppBarBuilder({String? title}) =>
      (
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
        final controller = scoreController;
        // On a phone the bar has no room for playing next to these, and there
        // the music is pinched.
        final hasZoomButtons = player == null || !isPhone(context);
        return AppBar(
          toolbarHeight: toolbarHeight,
          title: Text(
            title ?? score?.metadata.title ?? '',
            overflow: TextOverflow.ellipsis,
          ),
          actions: controller != null
              ? [
                  // Not while performing, where a tap that misses should not
                  // change anything.
                  if (score != null && !isPerforming)
                    ListenableBuilder(
                      listenable: GetIt.I<ScoresNotifier>(),
                      builder: (context, _) => FavouriteScoreButton(
                        score:
                            GetIt.I<ScoresNotifier>().getScore(
                              score.metadata.id,
                            ) ??
                            score.metadata,
                      ),
                    ),
                  if (player != null) PlaybackButtons(player: player),
                  if (hasZoomButtons) ...[
                    ZoomOutButton(onPressed: controller.zoomOut),
                    ZoomInButton(onPressed: controller.zoomIn),
                  ],
                  SideBarButton(
                    open: isSidebarOpen,
                    onPressed: isSidebarOpen ? closeSidebar : openSidebar,
                  ),
                ]
              : const [],
        );
      };

  static bool isPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width < SheetController.minPageWindowWidth &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  State<ScoreDetailsScaffold> createState() => _ScoreDetailsScaffoldState();
}

class _ScoreDetailsScaffoldState() extends State<ScoreDetailsScaffold> {
  static const saveDelay = Duration(milliseconds: 500);

  late final AppLifecycleListener lifecycle;

  late bool isSidebarOpen = !widget.isPerforming;

  final settings = GetIt.I<SettingsNotifier>();

  SheetController? scoreController;
  ScorePlayer? player;
  late final saveDebouncer = Debouncer<ScoreViewSettings>(
    delay: saveDelay,
    func: saveViewSettings,
  );

  @override
  void initState() {
    super.initState();
    recreateScoreController(widget.scoreViewSettings);
    settings.addListener(followPlaybackSetting);
    lifecycle = AppLifecycleListener(
      onHide: saveDebouncer.flush,
      onPause: saveDebouncer.flush,
    );
  }

  @override
  void didUpdateWidget(covariant ScoreDetailsScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPerforming != widget.isPerforming) {
      isSidebarOpen = !widget.isPerforming;
    }
    final settingsChanged =
        oldWidget.scoreViewSettings != widget.scoreViewSettings;
    if (oldWidget.score != widget.score) {
      saveDebouncer.flush();
      recreateScoreController(
        settingsChanged
            ? widget.scoreViewSettings
            : scoreController?.viewSettings ?? widget.scoreViewSettings,
      );
    } else if (settingsChanged && !saveDebouncer.isPending) {
      scoreController?.applyViewSettings(widget.scoreViewSettings);
    }
  }

  void recreateScoreController(ScoreViewSettings settings) {
    final old = scoreController;
    final score = widget.score;
    scoreController = score == null
        ? null
        : (SheetController(
              score: score.score,
              minZoom: ScoreViewSettings.minZoom,
              maxZoom: ScoreViewSettings.maxZoom,
            )
            ..applyViewSettings(settings)
            ..addListener(scheduleSave));
    recreatePlayer();
    old?.removeListener(scheduleSave);
    old?.dispose();
  }

  void followPlaybackSetting() {
    if (settings.value.playback != (player != null)) {
      setState(recreatePlayer);
    }
  }

  void recreatePlayer() {
    final controller = scoreController;
    player?.dispose();
    player = settings.value.playback && controller != null
        ? GetIt.I<ScorePlayer>(param1: controller)
        : null;
  }

  void scheduleSave() {
    final onScreen = scoreController?.viewSettings;
    if (widget.saveViewSettings == null || onScreen == null) {
      return;
    }
    saveDebouncer.invoke(onScreen);
  }

  Future<void> saveViewSettings(ScoreViewSettings onScreen) async {
    final save = widget.saveViewSettings;
    if (save != null && onScreen != widget.scoreViewSettings) {
      await save(onScreen);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Another page covers this one, and its buttons with it.
    if (!TickerMode.valuesOf(context).enabled) player?.pause();
  }

  void startPerforming() => widget.onPerformingChanged(true);

  void stopPerforming() => widget.onPerformingChanged(false);

  @override
  void dispose() {
    saveDebouncer.flush();
    lifecycle.dispose();
    settings.removeListener(followPlaybackSetting);
    player?.dispose();
    scoreController?.removeListener(scheduleSave);
    scoreController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final score = widget.score;
    final scoreController = this.scoreController;
    final bodyBuilder =
        widget.bodyBuilder ?? ScoreDetailsScaffold.defaultBodyBuilder;
    final appBarBuilder =
        widget.appBarBuilder ??
        ScoreDetailsScaffold.defaultAppBarBuilder(title: widget.title);
    final isPerforming = widget.isPerforming;
    return PopScope(
      canPop: !isPerforming,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : stopPerforming(),
      child: ListenableBuilder(
        listenable: Listenable.merge([player]),
        builder: (context, child) => KeepScreenOn(
          isWanted: isPerforming || player?.value == PlaybackActivity.playing,
          child: child!,
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: isPerforming ? 48 : kToolbarHeight),
          curve: Curves.easeOut,
          duration: kThemeAnimationDuration,
          builder: (context, toolbarHeight, child) => Scaffold(
            appBar: appBarBuilder(
              context,
              toolbarHeight: toolbarHeight,
              score: score,
              scoreController: scoreController,
              player: player,
              isPerforming: isPerforming,
              isSidebarOpen: isSidebarOpen,
              openSidebar: () => setState(() => isSidebarOpen = true),
              closeSidebar: () => setState(() => isSidebarOpen = false),
            ),
            body: Stack(
              fit: StackFit.expand,
              children: [
                if (score != null && scoreController != null)
                  bodyBuilder(
                    context,
                    score: score,
                    scoreController: scoreController,
                    annotations: widget.annotations,
                    isSidebarOpen: isSidebarOpen,
                    keptAsYourReading: widget.saveViewSettings != null,
                    startPerforming: startPerforming,
                    stopPerforming: stopPerforming,
                    delete: widget.onDelete,
                    update: widget.onUpdate,
                  ),
                if (score == null && !widget.isLoading)
                  widget.notFoundBuilder?.call(context) ??
                      const ScoreNotFound(),
                if (widget.isLoading) _loadingIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadingIndicator() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          CircularProgressIndicator(),
          Text('Loading score ...'),
        ],
      ),
    );
  }
}

final class const ScoreDetailBody({
  required final ScoreWithMusicxml score,
  required final SheetController viewController,
  final AnnotationsController? annotations,
  required final VoidCallback startPerforming,
  required final VoidCallback stopPerforming,
  required final bool isSidebarOpen,
  final bool keptAsYourReading = false,
  final VoidCallback? delete,
  final VoidCallback? update,
  super.key,
}) extends StatefulWidget {
  static const double minAboutWidth = 280;
  static const double maxAboutWidth = 440;

  @override
  State<ScoreDetailBody> createState() => _ScoreDetailBodyState();
}

class _ScoreDetailBodyState() extends State<ScoreDetailBody> {
  /// Keeps the sheet, and the place the reader is at in it, when turning the
  /// screen moves it from beside the side panel to under it.
  final _sheetKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final about = SingleChildScrollView(
      padding:
          const EdgeInsets.all(16) +
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: ScoreAbout(
        score: widget.score,
        controller: widget.viewController,
        onPerform: widget.startPerforming,
        keptAsYourReading: widget.keptAsYourReading,
        onDelete: widget.delete,
        onUpdate: widget.update,
      ),
    );

    final sheet = ValueListenableBuilder(
      key: _sheetKey,
      valueListenable: GetIt.I<SettingsNotifier>(),
      builder: (context, settings, _) {
        final look = settings.pageLook(theme.brightness);
        return ScoreSheet(
          controller: widget.viewController,
          palette: SheetPalette.lamp(
            brightness: look.brightness,
            warmth: look.warmth,
          ),
          hideEmptyParts: settings.hideEmptyParts,
          layout: settings.sheetLayout,
          annotations: widget.annotations,
        );
      },
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        return constraints.maxWidth > ScoreDetailBody.maxAboutWidth * 2
            ? _beside(context, constraints, about, sheet)
            : _over(constraints, about, sheet);
      },
    );
  }

  Widget _beside(
    BuildContext context,
    BoxConstraints constraints,
    Widget about,
    Widget sheet,
  ) {
    final width = (constraints.maxWidth * 0.38).clamp(
      ScoreDetailBody.minAboutWidth,
      ScoreDetailBody.maxAboutWidth,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          // What covers the right of the screen covers the panel.
          child: MediaQuery.removePadding(
            context: context,
            removeRight: widget.isSidebarOpen,
            child: sheet,
          ),
        ),
        AnimatedContainer(
          duration: kThemeAnimationDuration,
          curve: Curves.easeInOut,
          width: widget.isSidebarOpen ? width : 0,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: width,
              maxWidth: width,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
                child: about,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _over(BoxConstraints constraints, Widget about, Widget sheet) {
    return Stack(
      children: [
        Positioned.fill(child: sheet),
        AnimatedPositioned(
          duration: kThemeAnimationDuration,
          curve: Curves.easeInOut,
          top: 0,
          bottom: 0,
          right: widget.isSidebarOpen ? 0 : -constraints.maxWidth,
          width: constraints.maxWidth,
          child: Material(
            elevation: widget.isSidebarOpen ? 4 : 0,
            child: about,
          ),
        ),
      ],
    );
  }
}
