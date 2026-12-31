import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/behaviours/exception_or.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/widgets/sign_in_gate.dart';
import 'package:score/features/collections/behaviours/delete_collection.dart';
import 'package:score/features/collections/behaviours/delete_collection_entry.dart';
import 'package:score/features/collections/behaviours/delete_collection_with_its_scores.dart';
import 'package:score/features/collections/behaviours/mark_collection_viewed.dart';
import 'package:score/features/collections/behaviours/save_collection.dart';
import 'package:score/features/collections/behaviours/save_collection_entry.dart';
import 'package:score/features/collections/behaviours/save_collection_entry_view.dart';
import 'package:score/features/collections/behaviours/sync_collections.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/notifiers/collections_notifier.dart';
import 'package:score/features/collections/widgets/collection_cover_field.dart';
import 'package:score/features/collections/widgets/collection_cover_image.dart';
import 'package:score/features/collections/widgets/collection_description_field.dart';
import 'package:score/features/collections/widgets/collection_entry_description_field.dart';
import 'package:score/features/collections/widgets/collection_entry_title_field.dart';
import 'package:score/features/collections/widgets/collection_title_field.dart';
import 'package:score/features/collections/widgets/delete_collection_button.dart';
import 'package:score/features/collections/widgets/delete_collection_dialog.dart';
import 'package:score/features/collections/widgets/favourite_collection_button.dart';
import 'package:score/features/collections/widgets/open_collection_entry_button.dart';
import 'package:score/features/collections/widgets/remove_collection_entry_button.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/capo.dart';
import 'package:score/features/scores/debouncer.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/widgets/score_list/filter/score_search_field.dart';
import 'package:score/features/scores/widgets/score_list/score_card.dart';
import 'package:score/features/scores/widgets/score_list/score_library.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/router.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/widgets/error_snack_bar.dart';
import 'package:score/widgets/save_button.dart';
import 'package:score/widgets/semitones.dart';
import 'package:score/widgets/shared_with_field.dart';
import 'package:score/widgets/show_all_parts_button.dart';
import 'package:score/widgets/unsaved_changes_guard.dart';
import 'package:uuid/uuid.dart';

@RoutePage()
class const CollectionDetailPage({
  super.key,

  @PathParam('collectionId') required final String collectionId,
}) extends StatefulWidget implements AutoRouteWrapper {
  @override
  Widget wrappedRoute(BuildContext context) =>
      SignInGate(prompt: 'Sign in to open this collection.', child: this);

  @override
  State<CollectionDetailPage> createState() => _CollectionDetailPageState();
}

class _CollectionDetailPageState() extends State<CollectionDetailPage> {
  final _auth = GetIt.I<AuthNotifier>();
  final _scores = GetIt.I<ScoresNotifier>();
  final _collections = GetIt.I<CollectionsNotifier>();

  static const _uuid = Uuid();

  /// How long the window stays open for the server to answer.
  static const exitPatience = Duration(seconds: 3);

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _sharedWith = TextEditingController();
  final _filter = TextEditingController();

  final Map<String, GlobalKey<_EntryCardState>> _entryKeys = {};
  final Set<String> _entriesBeingRemoved = {};

  late String _collectionId;

  bool _dirty = false;
  bool _loading = true;

  bool _editing = false;
  bool _isStoppingEditing = false;

  String? _pointedAt;
  Timer? _pointing;

  /// Kept, because what was typed last is written as the page closes, and it
  /// is only known after that whether it was.
  late ScaffoldMessengerState _messenger;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _filter.addListener(_onFilterChanged);
    // A window that is closed ends the app without anything being disposed.
    _lifecycle = AppLifecycleListener(
      onExitRequested: () async {
        await _submitEntries().timeout(exitPatience, onTimeout: () => false);
        return AppExitResponse.exit;
      },
    );
    _collectionId = widget.collectionId == 'new'
        ? _uuid.v4()
        : widget.collectionId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  void _onFilterChanged() => setState(() {});

  @override
  void dispose() {
    _collections.removeListener(_takeStoredChanges);
    _pointing?.cancel();
    _lifecycle.dispose();
    _title.dispose();
    _description.dispose();
    _sharedWith.dispose();
    _filter
      ..removeListener(_onFilterChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.collectionId != 'new' &&
        _collections.getCollection(_collectionId) == null) {
      await GetIt.I<SyncCollections>()();
    }

    if (!mounted) return;
    _readFromStored();
    final stored = _collections.getCollection(_collectionId);
    // Opened, so it goes on top of the list, as a score does.
    if (stored != null) {
      unawaited(Future(() => GetIt.I<MarkCollectionViewed>()(_collectionId)));
    }
    setState(() {
      _loading = false;
      _editing =
          widget.collectionId == 'new' ||
          (stored != null && stored.canEdit && stored.entries.isEmpty);
    });

    _collections.addListener(_takeStoredChanges);

    await GetIt.I<SyncScores>()();
    if (widget.collectionId != 'new') {
      await GetIt.I<SyncCollections>()();
    }
    if (mounted && !_dirty) {
      _readFromStored();
      setState(() {});
    }
  }

  Future<void> _retry() async {
    setState(() => _loading = true);
    await GetIt.I<SyncCollections>()();
    if (!mounted) return;
    setState(() {
      _readFromStored();
      _loading = false;
    });
  }

  void _takeStoredChanges() {
    if (!mounted || _dirty) return;
    setState(_readFromStored);
  }

  void _readFromStored() {
    final collection = _collections.getCollection(_collectionId);
    void show(TextEditingController field, String text) {
      if (field.text != text) field.text = text;
    }

    show(_title, collection?.title ?? '');
    show(_description, collection?.description ?? '');
    show(_sharedWith, (collection?.sharedWith ?? const []).join('\n'));
    _dirty = false;
  }

  Collection? get _stored => _collections.getCollection(_collectionId);

  bool get _isOwner => _stored?.isOwner ?? true;

  bool get _canEdit => _stored?.canEdit ?? true;

  bool get _isStored => _stored != null;

  Future<void> _save() async {
    final title = _title.text;
    final description = _description.text;
    final sharedWith = _sharedWith.text;
    try {
      (await GetIt.I<SaveCollection>()(
        SaveCollectionParams(
          id: _collectionId,
          title: title,
          description: description,
          sharedWith: addressesIn(sharedWith),
        ),
      )).orThrow();
      if (!mounted) return;
      if (_title.text == title &&
          _description.text == description &&
          _sharedWith.text == sharedWith) {
        setState(_readFromStored);
      }
      if (widget.collectionId == 'new' && !_dirty) {
        context.router.replace(
          CollectionDetailRoute(collectionId: _collectionId),
        );
      }
    } catch (error) {
      if (mounted) _say('The collection could not be saved: $error');
    }
  }

  Future<void> _stopEditing() async {
    setState(() => _isStoppingEditing = true);
    final areEntriesWritten = await _submitEntries();
    if (mounted && _dirty) await _save();
    if (!mounted) return;
    setState(() {
      _isStoppingEditing = false;
      // What was refused is still in its field, to be tried again.
      _editing = _dirty || !areEntriesWritten;
    });
  }

  /// Answers whether all that is typed about the pieces is stored.
  Future<bool> _submitEntries() async {
    final written = await Future.wait([
      for (final key in _entryKeys.values) ?key.currentState?.submit(),
    ]);
    return written.every((isWritten) => isWritten);
  }

  void _open(CollectionEntry entry) {
    context.router.push(
      CollectionEntryRoute(
        collectionId: _collectionId,
        entryId: entry.id,
      ),
    );
  }

  /// Deletes the collection once its owner has said so, and the scores in it
  /// too when they asked for that ([DeleteCollectionDialog]).
  ///
  /// With its scores it is one request ([DeleteCollectionWithItsScores]), and
  /// the server does all of it or none of it: the collection goes, and every
  /// score in it but the ones that are also in a set or in another
  /// collection, which it keeps, since nothing is taken out of those behind
  /// their owner's back. Which ones those are is said once the page is left.
  Future<void> _delete() async {
    final stored = _stored;
    final deletion = await showDialog<CollectionDeletion>(
      context: context,
      builder: (context) => DeleteCollectionDialog(
        offersItsScores:
            (stored?.entries.isNotEmpty ?? false) &&
            _auth.value?.isScoreEditor == true,
      ),
    );
    if (deletion == null || !mounted) return;

    if (deletion == CollectionDeletion.collectionOnly) {
      try {
        (await GetIt.I<DeleteCollection>()(_collectionId)).orThrow();
        if (mounted) Navigator.of(context).pop();
      } catch (error) {
        if (mounted) _say('The collection could not be deleted: $error');
      }
      return;
    }

    final ({List<String> deleted, List<String> kept}) scores;
    try {
      scores = (await GetIt.I<DeleteCollectionWithItsScores>()(
        _collectionId,
      )).orThrow();
    } catch (error) {
      if (mounted) _say('The collection could not be deleted: $error');
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();

    final deleted = scores.deleted.length;
    final kept = scores.kept.length;
    if (kept == 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            deleted == 1
                ? 'The collection and its score are deleted.'
                : 'The collection and its $deleted scores are deleted.',
          ),
        ),
      );
      return;
    }
    const keptNamed = 5;
    final keptNames = [
      for (final scoreId in scores.kept.take(keptNamed))
        switch (_scores.getScore(scoreId)?.title) {
          final title? => '"$title"',
          null => 'one not on this device yet',
        },
      if (kept > keptNamed) '${kept - keptNamed} more',
    ].join(', ');
    final why = kept == 1
        ? 'One is kept, because it is also in a set or in another collection'
        : '$kept are kept, because they are also in a set or in another '
              'collection';
    messenger.showSnackBar(
      errorSnackBar(
        'The collection is deleted, and $deleted of the ${deleted + kept} '
        'scores in it. $why: $keptNames.',
      ),
    );
  }

  /// Answers whether it was written.
  Future<bool> _writeEntry({
    String? id,
    String? scoreId,
    String? title,
    String? description,
    int? transposition,
  }) async {
    try {
      (await GetIt.I<SaveCollectionEntry>()(
        SaveCollectionEntryParams(
          collectionId: _collectionId,
          id: id,
          scoreId: scoreId,
          title: title,
          description: description,
          transposition: transposition,
        ),
      )).orThrow();
      return true;
    } on ScoreAlreadyInCollectionException catch (already) {
      if (id != null) {
        _say(
          'That piece is in the collection twice; take one of the two'
          ' out before changing it.',
        );
      }
      _pointAt(already.entryId);
      return false;
    } on ApiException catch (error) {
      if (error.errorCode == ErrorCode.collectionEntryNotFound &&
          _entriesBeingRemoved.contains(id)) {
        return true;
      }
      _say(
        error.errorCode == ErrorCode.collectionEntryNotFound
            ? 'Somebody else took that piece out of the collection.'
            : 'That piece could not be put into the collection: $error',
      );
      return false;
    } catch (error) {
      _say('That piece could not be put into the collection: $error');
      return false;
    }
  }

  void _pointAt(String entryId) {
    if (!mounted) return;
    final target = _entryKeys[entryId]?.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        alignment: 0.5,
        duration: const Duration(milliseconds: 300),
      );
    }
    _pointing?.cancel();
    setState(() => _pointedAt = entryId);
    _pointing = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _pointedAt = null);
    });
  }

  void _say(String message) {
    if (_messenger.mounted) {
      _messenger.showSnackBar(errorSnackBar(message));
    }
  }

  String _stateOf(Collection? collection) {
    if (!_canEdit) return 'read only';
    if (_isStoppingEditing) return 'saving';
    if (_dirty) return 'not saved';
    if (collection == null) return 'new collection';
    return 'saved';
  }

  Widget _about(bool canEdit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CollectionTitleField(
          controller: _title,
          enabled: canEdit,
          onChanged: (_) => setState(() => _dirty = true),
        ),
        const SizedBox(height: 12),
        CollectionDescriptionField(
          controller: _description,
          enabled: canEdit,
          onChanged: (_) => setState(() => _dirty = true),
        ),
      ],
    );
  }

  Widget _entries(Collection? collection, bool canEdit) {
    // Not by the title a piece has in the collection: that is changed here, and
    // a card that moved once it was would leave another one under the finger.
    final entries = CollectionEntry.sortByScoreTitle(
      collection?.entries ?? const <CollectionEntry>[],
      (scoreId) => _scores.getScore(scoreId)?.title,
    );
    _entryKeys.removeWhere((id, _) => !entries.any((entry) => entry.id == id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'In this collection',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (!_isStored)
          const Text(
            'Save the collection first. What is in it is stored piece by'
            ' piece, so there has to be a collection to put them in.',
          )
        else if (entries.isEmpty)
          const Text(
            'Nothing in this collection yet. Add the pieces that'
            ' belong in it below.',
          )
        else
          for (final entry in entries)
            _EntryCard(
              key: _entryKeys.putIfAbsent(entry.id, GlobalKey.new),
              entry: entry,
              collectionId: _collectionId,
              canEdit: canEdit,
              pointedAt: _pointedAt == entry.id,
              score: _scores.getScore(entry.scoreId),
              onTitle: (text) => _writeEntry(id: entry.id, title: text),
              onDescription: (text) =>
                  _writeEntry(id: entry.id, description: text),
              onGroupTransposition: (semitones) =>
                  _writeEntry(id: entry.id, transposition: semitones),
              onRemove: () async {
                _entriesBeingRemoved.add(entry.id);
                try {
                  (await GetIt.I<DeleteCollectionEntry>()(
                    DeleteCollectionEntryParams(
                      collectionId: _collectionId,
                      entryId: entry.id,
                    ),
                  )).orThrow();
                  return true;
                } catch (error) {
                  _entriesBeingRemoved.remove(entry.id);
                  _say(
                    'That piece could not be taken out of the'
                    ' collection: $error',
                  );
                  return false;
                }
              },
            ),
      ],
    );
  }

  Widget _picker(Collection? collection) {
    final needle = _filter.text.trim();
    final entryOfScore = {
      for (final entry in collection?.entries ?? const <CollectionEntry>[])
        entry.scoreId: entry,
    };
    final scores = _scores.scores
        .where(
          (score) => score.matches(
            needle,
            otherTitle: entryOfScore[score.id]?.title,
          ),
        )
        .take(5)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Add a piece', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ScoreSearchField(controller: _filter),
        const SizedBox(height: 8),
        if (_scores.scores.isEmpty)
          const Text(
            'No scores on this device to add. They arrive with the'
            ' next sync.',
          )
        else
          for (final score in scores)
            switch (entryOfScore[score.id]) {
              final alreadyIn? => ScoreCard(
                score: score,
                otherTitle: switch (alreadyIn.title.trim()) {
                  '' => null,
                  final title when title == score.title => null,
                  final title => title,
                },
                onTap: () => _pointAt(alreadyIn.id),
                trailing: const [
                  Padding(
                    padding: EdgeInsets.all(12),
                    child: Tooltip(
                      message: 'Already in this collection',
                      child: Icon(Icons.check),
                    ),
                  ),
                ],
              ),
              null => ScoreCard(
                score: score,
                onTap: () => _writeEntry(scoreId: score.id),
                trailing: const [
                  Padding(
                    padding: EdgeInsets.all(12),
                    child: Tooltip(
                      message: 'Add to this collection',
                      child: Icon(Icons.add),
                    ),
                  ),
                ],
              ),
            },
      ],
    );
  }

  Widget _sharing() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Who can change it',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        const Text(
          'Every score viewer can read this collection and play from it. The people'
          ' here can change it too, one address per line. Deleting it, and who'
          ' is on this list, stays yours.',
        ),
        const SizedBox(height: 8),
        SharedWithField(
          controller: _sharedWith,
          onChanged: (_) => setState(() => _dirty = true),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _auth,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    // TODO: use ValueListenableBuilder
    if (_auth.value?.isScoreViewer != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Collection')),
        body: const Center(
          child: Text(
            'Collections are for score viewers, and this account is not one.',
          ),
        ),
      );
    }

    return UnsavedChangesGuard(
      unsaved: _dirty,
      child: ListenableBuilder(
        listenable: Listenable.merge([_collections, _scores]),
        builder: (context, _) {
          final collection = _stored;
          final canEdit = _canEdit;
          final editing = canEdit && _editing;

          if (!_loading && widget.collectionId != 'new' && collection == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Collection')),
              body: _NotOnThisDevice(onRetry: _retry),
            );
          }

          return Scaffold(
            appBar: AppBar(
              title: Text(collection?.displayTitle ?? 'New collection'),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(child: Text(_stateOf(collection))),
                ),
                if (collection != null)
                  FavouriteCollectionButton(collection: collection),
                if (editing) SaveButton(onPressed: _dirty ? _save : null),
                if (editing && _isStored)
                  IconButton(
                    tooltip: 'Done changing it',
                    icon: const Icon(Icons.check),
                    onPressed: _isStoppingEditing ? null : _stopEditing,
                  ),
                if (canEdit && !editing)
                  IconButton(
                    tooltip: 'Change the collection',
                    icon: const Icon(Icons.edit),
                    onPressed: () => setState(() => _editing = true),
                  ),
              ],
            ),
            body: _loading
                ? const Center(child: CircularProgressIndicator())
                : !editing && collection != null
                ? _CollectionOverview(
                    collection: collection,
                    canEdit: canEdit,
                    scoreOf: _scores.getScore,
                    onOpen: _open,
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (canEdit && collection != null) ...[
                          CollectionCoverField(collection: collection),
                          const SizedBox(height: 24),
                        ],
                        _about(canEdit),
                        const SizedBox(height: 24),
                        _entries(collection, canEdit),
                        const SizedBox(height: 24),
                        if (canEdit && _isStored) _picker(collection),
                        if (_isOwner) ...[
                          const SizedBox(height: 24),
                          _sharing(),
                          const SizedBox(height: 32),
                          if (_isStored)
                            DeleteCollectionButton(onPressed: _delete),
                        ],
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class const _CollectionOverview({
  required final Collection collection,
  required final bool canEdit,
  required final Score? Function(String scoreId) scoreOf,
  required final void Function(CollectionEntry entry) onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final entries = CollectionEntry.sortByTitle(
      collection.entries,
      (scoreId) => scoreOf(scoreId)?.title,
    );
    final description = collection.description.trim();

    final entryOfScore = <String, CollectionEntry>{};
    final scores = <Score>[];
    final unlisted = <CollectionEntry>[];
    for (final entry in entries) {
      final score = scoreOf(entry.scoreId);
      if (score == null) {
        unlisted.add(entry);
      } else {
        entryOfScore[score.id] = entry;
        scores.add(score);
      }
    }

    return ScoreLibrary(
      scores: scores,
      otherTitleOf: (score) {
        final title = entryOfScore[score.id]!.title.trim();
        return title.isEmpty || title == score.title ? null : title;
      },
      noteOf: (score) => _noteOf(entryOfScore[score.id]!),
      onScoreTapped: (score) => onOpen(entryOfScore[score.id]!),
      empty: entries.isNotEmpty
          ? ''
          : canEdit
          ? 'Nothing in this collection yet. Change the collection to add'
                ' pieces, or add them from the list of scores.'
          : 'Nothing in this collection yet.',
      header: [
        if (collection.hasCover)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CollectionCoverImage(
                  collection: collection,
                  width: 150,
                  height: 200,
                ),
              ),
            ),
          ),
        if (description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
            child: Text(description),
          ),
        ...unlisted.map(
          (entry) => _OverviewRow(
            entry: entry,
            score: null,
            onTap: () => onOpen(entry),
          ),
        ),
      ],
      footer: [
        if (collection.sharedWith.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Who can change it',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(collection.sharedWith.join(', ')),
              ],
            ),
          ),
      ],
    );
  }
}

String _noteOf(CollectionEntry entry) {
  final group = entry.transposition;
  return [
    if (entry.description.trim().isNotEmpty) entry.description.trim(),
    if (group != 0) 'group ${group > 0 ? '+' : ''}$group',
    if (capoFretForTransposition(group) case final fret?) 'capo $fret',
  ].join(' · ');
}

class const _OverviewRow({
  required final CollectionEntry entry,
  required final Score? score,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(
      color: theme.colorScheme.outline,
      fontStyle: FontStyle.italic,
    );
    final note = entry.description.trim();
    final group = entry.transposition;

    final title = switch (score) {
      _ when entry.title.trim().isNotEmpty => Text(entry.title.trim()),
      final score? => Text(score.title),
      null => Tooltip(
        message: entry.scoreId,
        child: Text('Not on this device yet', style: muted),
      ),
    };
    final details = [
      if (score == null && entry.title.trim().isNotEmpty)
        'Not on this device yet',
      if (note.isNotEmpty) note,
      if (group != 0) 'group ${group > 0 ? '+' : ''}$group',
      if (capoFretForTransposition(group) case final fret?) 'capo $fret',
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        title: title,
        subtitle: details.isEmpty ? null : Text(details),
        trailing: const Icon(Icons.play_arrow),
        onTap: onTap,
      ),
    );
  }
}

class const _NotOnThisDevice({
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'This collection is not on this device, and the server could not'
              ' be asked for it — or it has been deleted.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

class const _EntryCard({
  super.key,
  required final CollectionEntry entry,
  required final String collectionId,
  required final bool canEdit,

  required final bool pointedAt,
  required final Score? score,

  /// These three answer whether it was written.
  required final Future<bool> Function(String title) onTitle,
  required final Future<bool> Function(String description) onDescription,
  required final Future<bool> Function(int semitones) onGroupTransposition,

  /// Answers whether it was taken out.
  required final Future<bool> Function() onRemove,
}) extends StatefulWidget {
  @override
  State<_EntryCard> createState() => _EntryCardState();
}

class _EntryCardState() extends State<_EntryCard> {
  static const writeDelay = Duration(milliseconds: 500);

  /// What the two counters show, which is not always what is stored yet.
  ///
  /// A write is done once the server has answered it, and a counter that
  /// waited for that could be pressed once for every answer. So a counter
  /// follows its buttons at once and is written a moment after the last press:
  /// five semitones up is five presses and one write. Whatever is still
  /// waiting goes out when the card goes away or the app is put away.
  late int _groupTransposition = widget.entry.transposition;
  late int _myTransposition = widget.entry.view.transposition;

  late final _groupWrites = Debouncer<int>(
    delay: writeDelay,
    func: _writeGroupTransposition,
  );
  late final _myWrites = Debouncer<int>(
    delay: writeDelay,
    func: _writeMyTransposition,
  );
  late final AppLifecycleListener _lifecycle;

  final _titleField = GlobalKey<CollectionEntryTitleFieldState>();
  final _descriptionField = GlobalKey<CollectionEntryDescriptionFieldState>();

  Future<bool> _lastWrite = Future.value(true);
  bool _isBeingRemoved = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _flush, onPause: _flush);
  }

  @override
  void didUpdateWidget(_EntryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // What the store says now — the answer to a write, or a sync bringing in
    // what was changed elsewhere — is shown, unless presses are still waiting
    // to be written: those are the player's, and are written over it.
    if (oldWidget.entry.transposition != widget.entry.transposition &&
        _groupWrites.waiting == null) {
      _groupTransposition = widget.entry.transposition;
    }
    if (oldWidget.entry.view.transposition != widget.entry.view.transposition &&
        _myWrites.waiting == null) {
      _myTransposition = widget.entry.view.transposition;
    }
  }

  @override
  void dispose() {
    _flush();
    _lifecycle.dispose();
    super.dispose();
  }

  void _flush() {
    _groupWrites.flush();
    _myWrites.flush();
  }

  /// The server may take what is sent at the same time in any order, and keep
  /// the older text.
  Future<bool> _writeAfterEarlierOnes(Future<bool> Function() write) =>
      _lastWrite = _lastWrite.then((_) => write());

  /// Answers whether what is typed is stored.
  Future<bool> submit() async {
    _flush();
    final written = await Future.wait([
      _titleField.currentState!.submit(),
      _descriptionField.currentState!.submit(),
    ]);
    // A transposition that is refused says so and is put back by itself.
    await _lastWrite;
    return written.every((isWritten) => isWritten);
  }

  Future<void> _writeGroupTransposition(int semitones) async {
    final written = await _writeAfterEarlierOnes(
      () => widget.onGroupTransposition(semitones),
    );
    // Not written, and nothing waiting that would be: the counter says what
    // is stored again rather than what was meant.
    if (!written && mounted && _groupWrites.waiting == null) {
      setState(() => _groupTransposition = widget.entry.transposition);
    }
  }

  Future<void> _writeMyTransposition(int semitones) async {
    final written = await _saveMyView(transposition: semitones);
    if (!written && mounted && _myWrites.waiting == null) {
      setState(() => _myTransposition = widget.entry.view.transposition);
    }
  }

  /// Answers whether it was saved.
  Future<bool> _saveMyView({
    int? transposition,
    List<String>? hiddenParts,
  }) async {
    try {
      (await GetIt.I<SaveCollectionEntryView>()(
        SaveCollectionEntryViewParams(
          collectionId: widget.collectionId,
          entryId: widget.entry.id,
          transposition: transposition,
          hiddenParts: hiddenParts,
        ),
      )).orThrow();
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          errorSnackBar('How you read this one could not be saved: $error'),
        );
      }
      return false;
    }
  }

  /// A press that is still waiting is about a piece that is being taken out.
  /// So it is dropped, and the counters say what is stored for as long as the
  /// card is still there.
  Future<void> _remove() async {
    if (_isBeingRemoved) {
      return;
    }
    _groupWrites.cancel();
    _myWrites.cancel();
    setState(() {
      _isBeingRemoved = true;
      _groupTransposition = widget.entry.transposition;
      _myTransposition = widget.entry.view.transposition;
    });
    if (!await widget.onRemove() && mounted) {
      setState(() => _isBeingRemoved = false);
    }
  }

  Widget _name(ThemeData theme) {
    final muted = TextStyle(
      color: theme.colorScheme.outline,
      fontStyle: FontStyle.italic,
    );
    return switch (widget.score) {
      final score? => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(score.title, style: theme.textTheme.titleSmall),
          if (score.creatorNames.isNotEmpty)
            Text(
              score.creatorNames.join(', '),
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
      null => Tooltip(
        message: widget.entry.scoreId,
        child: Text('Not on this device yet', style: muted),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entry = widget.entry;
    final canChange = widget.canEdit && !_isBeingRemoved;
    final sum = _groupTransposition + _myTransposition;
    final read = sum.clamp(
      ScoreViewSettings.minTransposition,
      ScoreViewSettings.maxTransposition,
    );
    final capoFret = capoFretForTransposition(read);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: widget.pointedAt ? theme.colorScheme.secondaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _name(theme)),
                OpenCollectionEntryButton(
                  onPressed: () => context.router.push(
                    CollectionEntryRoute(
                      collectionId: widget.collectionId,
                      entryId: entry.id,
                    ),
                  ),
                ),
                if (_isBeingRemoved)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else if (widget.canEdit)
                  RemoveCollectionEntryButton(onPressed: _remove),
              ],
            ),
            const SizedBox(height: 8),
            CollectionEntryTitleField(
              key: _titleField,
              // Another client may have stored it with spaces around it.
              initialValue: entry.title.trim(),
              scoreTitle: widget.score?.title,
              enabled: canChange,
              onSubmitted: (title) =>
                  _writeAfterEarlierOnes(() => widget.onTitle(title)),
            ),
            const SizedBox(height: 8),
            CollectionEntryDescriptionField(
              key: _descriptionField,
              initialValue: entry.description,
              enabled: canChange,
              onSubmitted: (description) => _writeAfterEarlierOnes(
                () => widget.onDescription(description),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semitones(
                  label: 'all',
                  tooltip:
                      'The key this one is played in, counted in'
                      ' semitones from where it is written. Everyone sees'
                      ' this.',
                  value: _groupTransposition,
                  enabled: canChange,
                  onChanged: (semitones) {
                    setState(() => _groupTransposition = semitones);
                    _groupWrites.invoke(semitones);
                  },
                ),
                const Text('+'),
                Semitones(
                  label: 'me',
                  tooltip:
                      'How far you read it on top of that, again in'
                      ' semitones. Only you see this.',
                  value: _myTransposition,
                  enabled: true,
                  onChanged: (semitones) {
                    setState(() => _myTransposition = semitones);
                    _myWrites.invoke(semitones);
                  },
                ),
                Tooltip(
                  message:
                      'What the two of them come to: the key this one'
                      ' opens at for you.',
                  child: Text(
                    read == 0
                        ? '= as written'
                        : '= ${read > 0 ? '+' : ''}$read semitones'
                              '${read != sum ? ' (as far as it goes)' : ''}'
                              '${capoFret != null ? ' · capo $capoFret' : ''}',
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  entry.view.hiddenParts.isEmpty
                      ? 'every part on your screen'
                      : '${entry.view.hiddenParts.length} part'
                            '${entry.view.hiddenParts.length == 1 ? '' : 's'}'
                            ' off your screen',
                  style: theme.textTheme.bodySmall,
                ),
                if (entry.view.hiddenParts.isNotEmpty)
                  ShowAllPartsButton(
                    onPressed: () => _saveMyView(hiddenParts: const []),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
