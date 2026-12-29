import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/widgets/sign_in_gate.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/features/sets/widgets/favourite_set_button.dart';
import 'package:score/features/sets/widgets/set_poster_image.dart';
import 'package:score/features/sync/behaviours/syncer.dart';
import 'package:score/router.dart';
import 'package:score/widgets/offline_notice.dart';
import 'package:score/widgets/only_favourites_button.dart';
import 'package:score/widgets/sync_button.dart';

@RoutePage()
class const SetsPage({
  super.key,
}) extends StatefulWidget implements AutoRouteWrapper {
  @override
  Widget wrappedRoute(BuildContext context) =>
      SignInGate(prompt: 'Sign in to see your sets.', child: this);

  @override
  State<SetsPage> createState() => _SetsPageState();
}

class _SetsPageState() extends State<SetsPage> {
  final _auth = GetIt.I<AuthNotifier>();
  final _sets = GetIt.I<SetsNotifier>();
  final _query = TextEditingController();
  final _onlyFavourites = ValueNotifier(false);

  bool _offline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _query.dispose();
    _onlyFavourites.dispose();
    super.dispose();
  }

  Future<void> _sync() async {
    if (_auth.value?.isScoreViewer != true) return;

    final synced = await GetIt.I<SyncSets>()();
    await GetIt.I<SyncScores>()();

    if (mounted) {
      setState(
        () => _offline =
            synced is Failed<void> &&
            synced.reason is NoConnectionSyncerException,
      );
    }
  }

  String get _nothingMatches {
    final searched = _query.text.trim();
    if (!_onlyFavourites.value) return 'No set matches “$searched”.';
    return searched.isEmpty
        ? 'No favourites yet. The star on a set makes it one.'
        : 'No favourite set matches “$searched”.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _auth,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final mayView = _auth.value?.isScoreViewer == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sets'),
        actions: [if (mayView) const SyncButton()],
      ),
      floatingActionButton: mayView
          ? FloatingActionButton.extended(
              onPressed: () =>
                  context.router.push(SetDetailRoute(setId: 'new')),
              icon: const Icon(Icons.add),
              label: const Text('New set'),
            )
          : null,
      body: !mayView
          ? const Center(child: Text('Sets are for score viewers.'))
          : ListenableBuilder(
              listenable: Listenable.merge([
                _sets,
                _query,
                _onlyFavourites,
              ]),
              builder: (context, _) {
                final sets = _sets.sets;
                final matching = sets
                    .where(
                      (set) =>
                          (!_onlyFavourites.value || set.isFavourite) &&
                          set.matches(_query.text),
                    )
                    .toList(growable: false);

                final list = RefreshIndicator(
                  onRefresh: _sync,
                  child: sets.isEmpty
                      ? ListView(
                          children: [
                            if (_offline) const OfflineNotice(),
                            const SizedBox(height: 80),
                            const Padding(
                              padding: EdgeInsets.all(32),
                              child: Text(
                                'No sets yet. A set is a playlist for a gig:'
                                ' the scores that are played, in playing order,'
                                ' each in the key it is played in.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        )
                      : matching.isEmpty
                      ? ListView(
                          children: [
                            if (_offline) const OfflineNotice(),
                            Padding(
                              padding: const EdgeInsets.all(32),
                              child: Text(
                                _nothingMatches,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: matching.length + (_offline ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (_offline && index == 0) {
                              return const OfflineNotice();
                            }
                            final set = matching[index - (_offline ? 1 : 0)];
                            return _SetCard(set: set);
                          },
                        ),
                );

                // Nothing to search before there is something to find.
                if (sets.isEmpty) return list;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                      child: Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _query,
                              decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.search),
                                hintText: 'title or description',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          OnlyFavouritesButton(onlyFavourites: _onlyFavourites),
                        ],
                      ),
                    ),
                    Expanded(child: list),
                  ],
                );
              },
            ),
    );
  }
}

class const _SetCard({
  required final ScoreSet set,
}) extends StatelessWidget {
  String get _state {
    if (!set.isOwner) return 'shared with you';
    if (set.sharedWith.isNotEmpty) {
      return 'shared with ${set.sharedWith.length}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = set.entries.length;
    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(set.displayTitle, style: theme.textTheme.titleMedium),
            ),
            FavouriteSetButton(set: set),
          ],
        ),
        if (set.description.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(set.description, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              '$count score${count == 1 ? '' : 's'}',
              style: theme.textTheme.labelMedium,
            ),
            if (_state.isNotEmpty) ...[
              const SizedBox(width: 8),
              Chip(
                label: Text(_state),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ],
        ),
      ],
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.router.push(SetDetailRoute(setId: set.id)),
        // A poster is upright, so it stands at the side of the card rather
        // than across the top of it: as tall as an A-size sheet is for its
        // width, and cut to that shape when it is not one, so that every card
        // with a poster is the same height and the list reads as a list.
        child: !set.hasPoster
            ? Padding(padding: const EdgeInsets.all(16), child: about)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 72,
                    height: 102,
                    child: SetPosterImage(set: set),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: about,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
