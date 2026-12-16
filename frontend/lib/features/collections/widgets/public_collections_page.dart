import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/collections/behaviours/sync_collections.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/sync/behaviours/syncer.dart';
import 'package:score/router.dart';
import 'package:score/widgets/offline_notice.dart';
import 'package:score/widgets/sync_button.dart';

/// The collections their owners have made public, that are neither the
/// player's own nor shared with them.
///
/// They come down with every sync like the collections that are theirs, so
/// that one found here opens and plays without a network like any other. They
/// are kept off the list of collections all the same: that list is what a
/// player keeps, and every book somebody somewhere made public is not that.
/// This is where they are found instead, by title, the way a shelf in a library
/// is looked through.
@RoutePage()
class const PublicCollectionsPage({
  super.key,
}) extends StatefulWidget {
  @override
  State<PublicCollectionsPage> createState() => _PublicCollectionsPageState();
}

class _PublicCollectionsPageState() extends State<PublicCollectionsPage> {
  final _auth = GetIt.I<AuthNotifier>();
  final _collections = GetIt.I<CollectionsNotifier>();
  final _filter = TextEditingController();

  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _filter.addListener(_onFilterChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  void _onFilterChanged() => setState(() {});

  @override
  void dispose() {
    _filter
      ..removeListener(_onFilterChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> _sync() async {
    if (_auth.value?.isScoreViewer != true) return;

    final synced = await GetIt.I<SyncCollections>()();
    await GetIt.I<SyncScores>()();

    if (mounted) {
      setState(
        () => _offline =
            synced is Failed<void> &&
            synced.reason is NoConnectionSyncerException,
      );
    }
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
        title: const Text('Public collections'),
        actions: [if (mayView) const SyncButton()],
      ),
      body: !mayView
          ? const Center(child: Text('Collections are for score viewers.'))
          : ListenableBuilder(
              listenable: _collections,
              builder: (context, _) {
                final needle = _filter.text.trim().toLowerCase();
                final found =
                    _collections.collections
                        .where(
                          (collection) =>
                              collection.isPublic &&
                              !collection.isOwner &&
                              !collection.isSharedWithCaller,
                        )
                        .where(
                          (collection) =>
                              needle.isEmpty ||
                              collection.title.toLowerCase().contains(needle) ||
                              collection.description.toLowerCase().contains(
                                needle,
                              ),
                        )
                        .toList()
                      ..sort(
                        (a, b) => a.displayTitle.toLowerCase().compareTo(
                          b.displayTitle.toLowerCase(),
                        ),
                      );

                return RefreshIndicator(
                  onRefresh: _sync,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (_offline) const OfflineNotice(),
                      TextField(
                        controller: _filter,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Find a collection by its name',
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (found.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            needle.isEmpty
                                ? 'No public collections yet. A collection'
                                      ' its owner has made public can be read'
                                      ' by everyone who signs in, and turns up'
                                      ' here.'
                                : 'No public collection is called that.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        for (final collection in found)
                          _PublicCollectionCard(collection: collection),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class const _PublicCollectionCard({
  required final Collection collection,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = collection.entries.length;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.router.push(
          CollectionDetailRoute(collectionId: collection.id),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(collection.displayTitle, style: theme.textTheme.titleMedium),
              if (collection.description.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(collection.description, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 8),
              Text(
                '$count piece${count == 1 ? '' : 's'}',
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
