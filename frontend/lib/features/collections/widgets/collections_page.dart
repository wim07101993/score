import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/collections/behaviours/sync_collections.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/collections/widgets/collection_cover_image.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/sync/behaviours/syncer.dart';
import 'package:score/router.dart';
import 'package:score/widgets/offline_notice.dart';
import 'package:score/widgets/sync_button.dart';

@RoutePage()
class const CollectionsPage({
  super.key,
}) extends StatefulWidget {
  @override
  State<CollectionsPage> createState() => _CollectionsPageState();
}

class _CollectionsPageState() extends State<CollectionsPage> {
  final _auth = GetIt.I<AuthNotifier>();
  final _collections = GetIt.I<CollectionsNotifier>();
  final _query = TextEditingController();

  bool _offline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _query.dispose();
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
        title: const Text('Collections'),
        actions: [if (mayView) const SyncButton()],
      ),
      floatingActionButton: mayView
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // A book is uploaded as scores, which is an editor's to do.
                if (_auth.value?.isScoreEditor == true) ...[
                  FloatingActionButton.extended(
                    heroTag: 'upload a collection',
                    onPressed: () =>
                        context.router.push(const UploadCollectionRoute()),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Upload a collection'),
                  ),
                  const SizedBox(height: 12),
                ],
                FloatingActionButton.extended(
                  onPressed: () => context.router.push(
                    CollectionDetailRoute(collectionId: 'new'),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('New collection'),
                ),
              ],
            )
          : null,
      body: !mayView
          ? const Center(child: Text('Collections are for score viewers.'))
          : ListenableBuilder(
              listenable: Listenable.merge([_collections, _query]),
              builder: (context, _) {
                final collections = _collections.collections;
                final matching = collections
                    .where((collection) => collection.matches(_query.text))
                    .toList(growable: false);

                final list = RefreshIndicator(
                  onRefresh: _sync,
                  child: collections.isEmpty
                      ? ListView(
                          children: [
                            if (_offline) const OfflineNotice(),
                            const SizedBox(height: 80),
                            const Padding(
                              padding: EdgeInsets.all(32),
                              child: Text(
                                'No collections yet. A collection is a group'
                                ' of scores that belong together without being'
                                ' played in any order: a book they are printed'
                                ' in, or the repertoire of a band you play'
                                ' with.',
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
                                'No collection matches'
                                ' “${_query.text.trim()}”.',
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
                            final collection =
                                matching[index - (_offline ? 1 : 0)];
                            return _CollectionCard(collection: collection);
                          },
                        ),
                );

                // Nothing to search before there is something to find.
                if (collections.isEmpty) return list;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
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
                    Expanded(child: list),
                  ],
                );
              },
            ),
    );
  }
}

class const _CollectionCard({
  required final Collection collection,
}) extends StatelessWidget {
  String get _state {
    if (!collection.isOwner) return 'shared with you';
    if (collection.sharedWith.isNotEmpty) {
      return 'shared with ${collection.sharedWith.length}';
    }
    return '';
  }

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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: CollectionCoverImage(
                  collection: collection,
                  width: 56,
                  height: 72,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      collection.displayTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (collection.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        collection.description,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          '$count piece${count == 1 ? '' : 's'}',
                          style: theme.textTheme.labelMedium,
                        ),
                        if (_state.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Chip(
                            label: Text(_state),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
