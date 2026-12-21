import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/links/behaviours/open_link.dart';
import 'package:score/features/links/models.dart';
import 'package:score/features/links/widgets/link_not_opened.dart';
import 'package:score/features/links/widgets/link_notice.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_scaffold.dart';
import 'package:score/features/scores/widgets/score_detail/score_not_found.dart';
import 'package:score/router.dart';

/// The score a link opens, for whoever was handed the link.
///
/// It is the one page that asks nobody who they are: it does not wait for a
/// sign-in and does not look at one. What it draws is the score as every page
/// draws one, read the way the reader likes, with nothing of the library
/// around it, since a link opens one score and the library is not theirs.
/// Somebody who is signed in sees the same page, which is what lets whoever
/// made a link look at what they are handing out.
@RoutePage()
class const LinkedScorePage({
  super.key,
  @PathParam('linkId') required final String linkId,
  @QueryParam('isPerforming') final bool? isPerforming,
}) extends StatefulWidget {
  @override
  State<LinkedScorePage> createState() => _LinkedScorePageState();
}

class _LinkedScorePageState() extends State<LinkedScorePage> {
  bool isLoading = true;
  OpenedLink? opened;

  /// Why the link could not be opened, when it could not: not the same thing
  /// as a link that opens nothing, and not said the same way.
  Exception? failure;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => openLink());
  }

  @override
  void didUpdateWidget(covariant LinkedScorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.linkId != widget.linkId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => openLink());
    }
  }

  Future<void> openLink() async {
    if (!mounted) {
      return;
    }
    final linkId = widget.linkId;
    setState(() {
      isLoading = true;
      opened = null;
      failure = null;
    });

    final result = await GetIt.I<OpenLink>()(linkId);
    if (!mounted || widget.linkId != linkId) {
      return;
    }

    setState(() {
      isLoading = false;
      switch (result) {
        case Success(:final value):
          opened = value;
        case Failed(:final reason):
          failure = reason;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final opened = this.opened;
    final failure = this.failure;
    final isPerforming = widget.isPerforming ?? false;
    return ScoreDetailsScaffold(
      isLoading: isLoading,
      score: opened?.score,
      notFoundBuilder: (context) => failure == null
          ? const ScoreNotFound(
              message:
                  'This link does not open a score. It has run out, or it '
                  'is not the whole of the link you were given. Whoever '
                  'gave it to you can make you a new one.',
            )
          : LinkNotOpened(failure: failure, onRetry: openLink),
      isPerforming: isPerforming,
      onPerformingChanged: (isPerforming) => context.router.navigate(
        LinkedScoreRoute(
          linkId: widget.linkId,
          isPerforming: isPerforming ? true : null,
        ),
      ),
      bodyBuilder:
          (
            context, {
            required score,
            required scoreController,
            required isSidebarOpen,
            required keptAsYourReading,
            required startPerforming,
            required stopPerforming,
            required delete,
          }) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Not on the stand: there the screen is the music's.
              if (opened != null && !isPerforming)
                LinkNotice(link: opened.link),
              Expanded(
                child: ScoreDetailBody(
                  score: score,
                  viewController: scoreController,
                  startPerforming: startPerforming,
                  stopPerforming: stopPerforming,
                  isSidebarOpen: isSidebarOpen,
                  throughALink: true,
                ),
              ),
            ],
          ),
    );
  }
}
