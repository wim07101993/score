import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/score_controller_extensions.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/side_bar_button.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_in_button.dart';
import 'package:score/features/scores/widgets/score_detail/app_bar/zoom_out_button.dart';
import 'package:score/features/scores/widgets/score_detail/score_about.dart';
import 'package:score/features/scores/widgets/score_detail/score_not_found.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

typedef ScoreDetailAppBarBuilder = PreferredSizeWidget Function(
  BuildContext context,
  double toolbarHeight,
  ScoreWithMusicxml? score,
  ScoreController? scoreController,
  bool isPerforming,
  bool isSidebarOpen,
  VoidCallback openSidebar,
  VoidCallback closeSidebar,
);

typedef ScoreDetailBodyBuilder = Widget Function(
  BuildContext context,
  ScoreWithMusicxml metadata,
  ScoreController viewController,
  bool isSidebarOpen,
  bool keptAsYourReading,
  VoidCallback startPerforming,
  VoidCallback stopPerforming,
);

class const ScoreDetailsScaffold({
  required final bool isLoading,
  required final ScoreWithMusicxml? score,
  final ScoreViewSettings scoreViewSettings =
      const ScoreViewSettings.defaultView(),
  final void Function(ScoreViewSettings)? saveViewSettings,
  final ScoreDetailAppBarBuilder? appBarBuilder,
  final Widget Function(BuildContext context)? notFoundBuilder,
  final ScoreDetailBodyBuilder? bodyBuilder,
  required final bool isPerforming,
  required final void Function(bool isPerforming) onPerformingChanged,
  super.key,
}) extends StatefulWidget {
  static ScoreDetailBodyBuilder defaultBodyBuilder =
      (
        BuildContext context,
        ScoreWithMusicxml score,
        ScoreController viewController,
        bool isSidebarOpen,
        bool keptAsYourReading,
        VoidCallback startPerforming,
        VoidCallback stopPerforming,
      ) {
        return ScoreDetailBody(
          score: score,
          viewController: viewController,
          startPerforming: startPerforming,
          stopPerforming: stopPerforming,
          isSidebarOpen: isSidebarOpen,
          keptAsYourReading: keptAsYourReading,
        );
      };

  static ScoreDetailAppBarBuilder defaultAppBarBuilder =
      (
        BuildContext context,
        double toolbarHeight,
        ScoreWithMusicxml? score,
        ScoreController? scoreController,
        bool isPerforming,
        bool isSidebarOpen,
        VoidCallback openSidebar,
        VoidCallback closeSidebar,
      ) {
        final controller = scoreController;
        final title = score?.metadata.title ?? '';
        return AppBar(
          toolbarHeight: toolbarHeight,
          title: Text(title, overflow: TextOverflow.ellipsis),
          actions: controller != null
              ? [
                  ZoomOutButton(onPressed: controller.zoomOut),
                  ZoomInButton(onPressed: controller.zoomIn),
                  SideBarButton(
                    open: isSidebarOpen,
                    onPressed: isSidebarOpen ? closeSidebar : openSidebar,
                  ),
                ]
              : const [],
        );
      };

  @override
  State<ScoreDetailsScaffold> createState() => _ScoreDetailsScaffoldState();
}

class _ScoreDetailsScaffoldState extends State<ScoreDetailsScaffold> {
  static const saveDelay = Duration(milliseconds: 500);

  late final AppLifecycleListener lifecycle;

  late bool isSidebarOpen = !widget.isPerforming;

  ScoreController? scoreController;
  Timer? scheduledSave;

  @override
  void initState() {
    super.initState();
    recreateScoreController(widget.scoreViewSettings);
    lifecycle = AppLifecycleListener(
      onHide: flushScheduledSave,
      onPause: flushScheduledSave,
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
      flushScheduledSave();
      recreateScoreController(
        settingsChanged
            ? widget.scoreViewSettings
            : scoreController?.viewSettings ?? widget.scoreViewSettings,
      );
    } else if (settingsChanged && !(scheduledSave?.isActive ?? false)) {
      scoreController?.applyViewSettings(widget.scoreViewSettings);
    }
  }

  void recreateScoreController(ScoreViewSettings settings) {
    final old = scoreController;
    final score = widget.score;
    scoreController = score == null
        ? null
        : (ScoreController(score: score.score)
            ..applyViewSettings(settings)
            ..addListener(scheduleSave));
    old?.removeListener(scheduleSave);
    old?.dispose();
  }

  void scheduleSave() {
    if (widget.saveViewSettings == null) {
      return;
    }
    scheduledSave?.cancel();
    scheduledSave = Timer(saveDelay, saveViewSettings);
  }

  void flushScheduledSave() {
    if (scheduledSave?.isActive ?? false) {
      saveViewSettings();
    }
  }

  void saveViewSettings() {
    scheduledSave?.cancel();
    final save = widget.saveViewSettings;
    final onScreen = scoreController?.viewSettings;
    if (save == null || onScreen == null) {
      return;
    }
    if (onScreen != widget.scoreViewSettings) {
      save(onScreen);
    }
  }

  void startPerforming() => widget.onPerformingChanged(true);

  void stopPerforming() => widget.onPerformingChanged(false);

  @override
  void dispose() {
    flushScheduledSave();
    lifecycle.dispose();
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
        widget.appBarBuilder ?? ScoreDetailsScaffold.defaultAppBarBuilder;
    final isPerforming = widget.isPerforming;
    return PopScope(
      canPop: !isPerforming,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : stopPerforming(),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: isPerforming ? 48 : kToolbarHeight),
        curve: Curves.easeOut,
        duration: kThemeAnimationDuration,
        builder: (context, toolbarHeight, child) => Scaffold(
          appBar: appBarBuilder(
            context,
            toolbarHeight,
            score,
            scoreController,
            isPerforming,
            isSidebarOpen,
            () => setState(() => isSidebarOpen = true),
            () => setState(() => isSidebarOpen = false),
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (score != null && scoreController != null)
                bodyBuilder(
                  context,
                  score,
                  scoreController,
                  isSidebarOpen,
                  widget.saveViewSettings != null,
                  startPerforming,
                  stopPerforming,
                ),
              if (score == null && !widget.isLoading)
                widget.notFoundBuilder?.call(context) ?? const ScoreNotFound(),
              if (widget.isLoading) _loadingIndicator(),
            ],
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
  required final ScoreController viewController,
  required final VoidCallback startPerforming,
  required final VoidCallback stopPerforming,
  required final bool isSidebarOpen,
  final bool keptAsYourReading = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<ScoreDetailBody> createState() => _ScoreDetailBodyState();
}

class _ScoreDetailBodyState extends State<ScoreDetailBody> {
  static const double minAboutWidth = 280;
  static const double maxAboutWidth = 440;

  final settings = GetIt.I<SettingsNotifier>();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final about = SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ScoreAbout(
        score: widget.score,
        controller: widget.viewController,
        onPerform: widget.startPerforming,
        keptAsYourReading: widget.keptAsYourReading,
      ),
    );

    final sheet = ValueListenableBuilder(
      valueListenable: settings,
      builder: (context, settings, _) {
        final look = settings.pageLook(theme.brightness);
        return ScoreSheet(
          controller: widget.viewController,
          palette: SheetPalette.lamp(
            brightness: look.brightness,
            warmth: look.warmth,
          ),
        );
      },
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        return constraints.maxWidth > maxAboutWidth * 2
            ? _beside(constraints, about, sheet)
            : _over(constraints, about, sheet);
      },
    );
  }

  Widget _beside(
    BoxConstraints constraints,
    Widget about,
    Widget sheet,
  ) {
    final width = (constraints.maxWidth * 0.38).clamp(
      minAboutWidth,
      maxAboutWidth,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: sheet),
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
