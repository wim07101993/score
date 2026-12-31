import 'dart:async';
import 'dart:typed_data';

import 'package:auto_route/auto_route.dart';
import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/behaviours/exception_or.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/widgets/sign_in_gate.dart';
import 'package:score/features/scores/behaviours/sync_scores.dart';
import 'package:score/features/scores/capo.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/notifiers/scores_notifier.dart';
import 'package:score/features/scores/widgets/score_list/filter/score_search_field.dart';
import 'package:score/features/scores/widgets/score_list/score_card.dart';
import 'package:score/features/sets/behaviours/delete_set.dart';
import 'package:score/features/sets/behaviours/delete_set_entry.dart';
import 'package:score/features/sets/behaviours/delete_set_poster.dart';
import 'package:score/features/sets/behaviours/delete_set_with_its_scores.dart';
import 'package:score/features/sets/behaviours/mark_set_viewed.dart';
import 'package:score/features/sets/behaviours/pick_poster_image.dart';
import 'package:score/features/sets/behaviours/save_set.dart';
import 'package:score/features/sets/behaviours/save_set_entry.dart';
import 'package:score/features/sets/behaviours/save_set_entry_view.dart';
import 'package:score/features/sets/behaviours/save_set_poster.dart';
import 'package:score/features/sets/behaviours/sync_sets.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/notifiers/sets_notifier.dart';
import 'package:score/features/sets/widgets/choose_poster_button.dart';
import 'package:score/features/sets/widgets/delete_set_button.dart';
import 'package:score/features/sets/widgets/delete_set_dialog.dart';
import 'package:score/features/sets/widgets/entry_description_field.dart';
import 'package:score/features/sets/widgets/favourite_set_button.dart';
import 'package:score/features/sets/widgets/move_entry_down_button.dart';
import 'package:score/features/sets/widgets/move_entry_up_button.dart';
import 'package:score/features/sets/widgets/open_score_button.dart';
import 'package:score/features/sets/widgets/remove_entry_button.dart';
import 'package:score/features/sets/widgets/set_description_field.dart';
import 'package:score/features/sets/widgets/set_poster_image.dart';
import 'package:score/features/sets/widgets/set_title_field.dart';
import 'package:score/features/sets/widgets/take_poster_down_button.dart';
import 'package:score/router.dart';
import 'package:score/widgets/add_paper_entry_button.dart';
import 'package:score/widgets/error_snack_bar.dart';
import 'package:score/widgets/paper_entry_field.dart';
import 'package:score/widgets/save_button.dart';
import 'package:score/widgets/semitones.dart';
import 'package:score/widgets/shared_with_field.dart';
import 'package:score/widgets/show_all_parts_button.dart';
import 'package:score/widgets/unsaved_changes_guard.dart';
import 'package:uuid/uuid.dart';

@RoutePage()
class const SetDetailPage({
  super.key,

  @PathParam('setId') required final String setId,
}) extends StatefulWidget implements AutoRouteWrapper {
  @override
  Widget wrappedRoute(BuildContext context) =>
      SignInGate(prompt: 'Sign in to open this set.', child: this);

  @override
  State<SetDetailPage> createState() => _SetDetailPageState();
}

class _SetDetailPageState() extends State<SetDetailPage> {
  final _auth = GetIt.I<AuthNotifier>();
  final _scores = GetIt.I<ScoresNotifier>();
  final _sets = GetIt.I<SetsNotifier>();

  static const _uuid = Uuid();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _sharedWith = TextEditingController();
  final _filter = TextEditingController();
  final _paperEntry = TextEditingController();
  final _paperEntryFocus = FocusNode();

  late String _setId;
  final Set<String> _adding = {};
  static const _paperEntryKey = '';

  bool _dirty = false;

  /// Whether a poster is being put up or taken down right now. It is written
  /// as it is picked, like a song is added, so there is nothing to save — but
  /// a picture takes a moment to send, and a second pick in that moment would
  /// race the first.
  bool _changingPoster = false;

  bool _editing = false;
  bool _loading = true;

  /// The last write of a song in the set. A write starts from what is stored
  /// of the song, so the next one has to wait for it.
  Future<void> _entryWrites = Future.value();

  /// Outlives the page: what was typed last is written as the page closes.
  late ScaffoldMessengerState _messenger;

  @override
  void initState() {
    super.initState();
    _filter.addListener(_onFilterChanged);
    _setId = widget.setId == 'new' ? _uuid.v4() : widget.setId;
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
    _sets.removeListener(_takeStoredChanges);
    _title.dispose();
    _description.dispose();
    _sharedWith.dispose();
    _filter
      ..removeListener(_onFilterChanged)
      ..dispose();
    _paperEntry.dispose();
    _paperEntryFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.setId != 'new' && _sets.getSet(_setId) == null) {
      await GetIt.I<SyncSets>()();
    }

    if (!mounted) return;
    _readFromStored();
    final stored = _sets.getSet(_setId);
    // Opened, so it goes on top of the list, as a score does.
    if (stored != null) {
      unawaited(Future(() => GetIt.I<MarkSetViewed>()(_setId)));
    }
    setState(() {
      _loading = false;
      _editing =
          widget.setId == 'new' ||
          (stored != null && stored.isOwner && stored.entries.isEmpty);
    });

    _sets.addListener(_takeStoredChanges);

    await GetIt.I<SyncScores>()();
    if (widget.setId != 'new') {
      await GetIt.I<SyncSets>()();
    }
    if (mounted && !_dirty) {
      _readFromStored();
      setState(() {});
    }
  }

  Future<void> _retry() async {
    setState(() => _loading = true);
    await GetIt.I<SyncSets>()();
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
    final set = _sets.getSet(_setId);
    void show(TextEditingController field, String text) {
      if (field.text != text) field.text = text;
    }

    show(_title, set?.title ?? '');
    show(_description, set?.description ?? '');
    show(_sharedWith, (set?.sharedWith ?? const []).join('\n'));
    _dirty = false;
  }

  ScoreSet? get _stored => _sets.getSet(_setId);

  bool get _isOwner => _stored?.isOwner ?? true;

  bool get _isStored => _stored != null;

  Future<void> _save() async {
    final title = _title.text;
    final description = _description.text;
    final sharedWith = _sharedWith.text;
    try {
      (await GetIt.I<SaveSet>()(
        SaveSetParams(
          id: _setId,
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
      if (widget.setId == 'new' && !_dirty) {
        context.router.replace(SetDetailRoute(setId: _setId));
      }
    } catch (error) {
      if (mounted) _say('The set could not be saved: $error');
    }
  }

  Future<void> _stopEditing() async {
    if (_dirty) await _save();
    if (!mounted || _dirty) return;
    setState(() => _editing = false);
  }

  void _playFrom(SetEntry entry) {
    context.router.push(
      SetEntryRoute(setId: _setId, entryId: entry.id, isPerforming: true),
    );
  }

  /// Deletes the set once its owner has said so, and the scores in it too
  /// when they asked for that ([DeleteSetDialog]).
  ///
  /// With its scores it is one request ([DeleteSetWithItsScores]), and the
  /// server does all of it or none of it: the set goes, and every score in it
  /// but the ones that are also in another set or in a collection, which it
  /// keeps, since nothing is taken out of those behind their owner's back.
  /// Which ones those are is said once the page is left.
  Future<void> _delete() async {
    final stored = _stored;
    final deletion = await showDialog<SetDeletion>(
      context: context,
      builder: (context) => DeleteSetDialog(
        offersItsScores:
            (stored?.entries.any((entry) => entry.scoreId != null) ?? false) &&
            _auth.value?.isScoreEditor == true,
      ),
    );
    if (deletion == null || !mounted) return;

    if (deletion == SetDeletion.setOnly) {
      try {
        (await GetIt.I<DeleteSet>()(_setId)).orThrow();
        if (mounted) Navigator.of(context).pop();
      } catch (error) {
        if (mounted) _say('The set could not be deleted: $error');
      }
      return;
    }

    final ({List<String> deleted, List<String> kept}) scores;
    try {
      scores = (await GetIt.I<DeleteSetWithItsScores>()(_setId)).orThrow();
    } catch (error) {
      if (mounted) _say('The set could not be deleted: $error');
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
                ? 'The set and its score are deleted.'
                : 'The set and its $deleted scores are deleted.',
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
        ? 'One is kept, because it is also in another set or in a collection'
        : '$kept are kept, because they are also in another set or in a '
              'collection';
    messenger.showSnackBar(
      errorSnackBar(
        'The set is deleted, and $deleted of the ${deleted + kept} scores in '
        'it. $why: $keptNames.',
      ),
    );
  }

  Future<bool> _writeEntry({
    String? id,
    String? scoreId,
    String? description,
    int? transposition,
    int? position,
  }) => _afterEntryWrites(
    () async => (await GetIt.I<SaveSetEntry>()(
      SaveSetEntryParams(
        setId: _setId,
        id: id,
        scoreId: scoreId,
        description: description,
        transposition: transposition,
        position: position,
      ),
    )).orThrow(),
    failure: 'That song could not be written into the set',
  );

  Future<void> _removeEntry(String entryId) => _afterEntryWrites(
    () async => (await GetIt.I<DeleteSetEntry>()(
      DeleteSetEntryParams(setId: _setId, entryId: entryId),
    )).orThrow(),
    failure: 'That song could not be taken out',
  );

  /// Whether [write] succeeded; when it did not, the user is told [failure].
  Future<bool> _afterEntryWrites(
    Future<void> Function() write, {
    required String failure,
  }) {
    final written = _entryWrites.then((_) async {
      try {
        await write();
        return true;
      } catch (error) {
        if (_messenger.mounted) {
          _messenger.showSnackBar(errorSnackBar('$failure: $error'));
        }
        return false;
      }
    });
    _entryWrites = written;
    return written;
  }

  Future<void> _addScore(String scoreId) async {
    if (!_adding.add(scoreId)) {
      return;
    }
    try {
      await _writeEntry(scoreId: scoreId);
    } finally {
      _adding.remove(scoreId);
    }
  }

  Future<void> _choosePoster() async {
    final picked = await GetIt.I<PickPosterImage>()();
    if (!mounted) return;
    final Uint8List picture;
    switch (picked) {
      case Failed(:final reason):
        _say('That file could not be read: $reason');
        return;
      case Success(:final value):
        if (value == null) return;
        picture = value;
    }

    setState(() => _changingPoster = true);
    try {
      (await GetIt.I<SaveSetPoster>()(
        SaveSetPosterParams(setId: _setId, picture: picture),
      )).orThrow();
    } catch (error) {
      if (mounted) {
        _say(
          'The poster could not be put up: '
          '${error is FormatException ? error.message : error}',
        );
      }
    } finally {
      if (mounted) setState(() => _changingPoster = false);
    }
  }

  Future<void> _takePosterDown() async {
    setState(() => _changingPoster = true);
    try {
      (await GetIt.I<DeleteSetPoster>()(_setId)).orThrow();
    } catch (error) {
      if (mounted) _say('The poster could not be taken down: $error');
    } finally {
      if (mounted) setState(() => _changingPoster = false);
    }
  }

  void _say(String message) {
    ScaffoldMessenger.of(context).showSnackBar(errorSnackBar(message));
  }

  String _stateOf(ScoreSet? set) {
    if (!_isOwner) {
      return 'shared with you';
    }
    if (_dirty) return 'not saved';
    if (set == null) return 'new set';
    return 'saved';
  }

  Widget _about(bool owner) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SetTitleField(
          controller: _title,
          enabled: owner,
          onChanged: (_) => setState(() => _dirty = true),
        ),
        const SizedBox(height: 12),
        SetDescriptionField(
          controller: _description,
          enabled: owner,
          onChanged: (_) => setState(() => _dirty = true),
        ),
      ],
    );
  }

  Widget _poster(ScoreSet? set) {
    final hasPoster = set?.hasPoster ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Poster', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        if (set == null)
          const Text(
            'Save the set first. The poster is put up on the set, so there'
            ' has to be a set to put it on.',
          )
        else ...[
          const Text(
            'The poster of the gig: a JPEG, PNG or WebP of at most 10 MB.'
            ' Everyone the set is shared with sees it, on the list of sets'
            ' and here.',
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (hasPoster) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 96,
                    height: 96 / posterAspectRatio,
                    child: SetPosterImage(set: set),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ChoosePosterButton(
                      replacing: hasPoster,
                      onPressed: _changingPoster ? null : _choosePoster,
                    ),
                    if (hasPoster)
                      TakePosterDownButton(
                        onPressed: _changingPoster ? null : _takePosterDown,
                      ),
                    if (_changingPoster)
                      const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _entries(ScoreSet? set, bool owner) {
    final entries = set?.entries ?? const <SetEntry>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Played in this order',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (!_isStored)
          const Text(
            'Save the set first. What is played in it is stored song by song,'
            ' so there has to be a set to put them in.',
          )
        else if (entries.isEmpty)
          const Text(
            'Nothing in this set yet. Add the scores that are played'
            ' below.',
          )
        else
          for (var index = 0; index < entries.length; index++)
            _EntryCard(
              key: ValueKey(entries[index].id),
              entry: entries[index],
              index: index,
              count: entries.length,
              setId: _setId,
              owner: owner,
              score: switch (entries[index].scoreId) {
                final scoreId? => _scores.getScore(scoreId),
                null => null,
              },
              onMove: (to) => _writeEntry(id: entries[index].id, position: to),
              onDescription: (text) =>
                  _writeEntry(id: entries[index].id, description: text),
              onBandTransposition: (semitones) =>
                  _writeEntry(id: entries[index].id, transposition: semitones),
              onRemove: () => _removeEntry(entries[index].id),
            ),
      ],
    );
  }

  Widget _picker() {
    final needle = _filter.text.trim();
    final scores = _scores.scores
        .where((score) => score.matches(needle))
        .take(5)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Add a score', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ScoreSearchField(controller: _filter),
        const SizedBox(height: 8),
        if (scores.isEmpty)
          const Text(
            'No scores on this device to add. They arrive with the'
            ' next sync.',
          )
        else
          for (final score in scores)
            ScoreCard(
              score: score,
              onTap: () => _addScore(score.id),
              trailing: const [
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Tooltip(
                    message: 'Add to this set',
                    child: Icon(Icons.add),
                  ),
                ),
              ],
            ),
        const SizedBox(height: 16),
        const Text(
          'Or a song played from paper. What you write is what the band sees'
          ' in the running order; it may be left empty.',
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: PaperEntryField(
                controller: _paperEntry,
                focusNode: _paperEntryFocus,
                hintText: 'Encore — from the folder',
                onChanged: (_) {},
                onSubmitted: (_) => _addPaperEntry(),
              ),
            ),
            const SizedBox(width: 8),
            AddPaperEntryButton(onPressed: _addPaperEntry),
          ],
        ),
      ],
    );
  }

  Future<void> _addPaperEntry() async {
    if (!_adding.add(_paperEntryKey)) {
      return;
    }
    try {
      final description = _paperEntry.text.trim();
      final written = await _writeEntry(description: description);
      if (!mounted) return;
      if (written && _paperEntry.text.trim() == description) {
        _paperEntry.clear();
      }
      _paperEntryFocus.requestFocus();
    } finally {
      _adding.remove(_paperEntryKey);
    }
  }

  Widget _sharing() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Shared with', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        const Text(
          'One address per line. Everyone here can read the set and play from'
          ' it; changing it stays yours.',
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
    if (_auth.value?.isScoreViewer != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Set')),
        body: const Center(
          child: Text(
            'Sets are for score viewers, and this account is not one.',
          ),
        ),
      );
    }

    return UnsavedChangesGuard(
      unsaved: _dirty,
      child: ListenableBuilder(
        listenable: _sets,
        builder: (context, _) {
          final set = _stored;
          final owner = _isOwner;
          final editing = owner && _editing;

          if (!_loading && widget.setId != 'new' && set == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Set')),
              body: _NotOnThisDevice(onRetry: _retry),
            );
          }

          return Scaffold(
            appBar: AppBar(
              title: Text(set?.displayTitle ?? 'New set'),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(child: Text(_stateOf(set))),
                ),
                if (set != null) FavouriteSetButton(set: set),
                if (editing) SaveButton(onPressed: _dirty ? _save : null),
                if (editing && _isStored)
                  IconButton(
                    tooltip: 'Done changing it',
                    icon: const Icon(Icons.check),
                    onPressed: _stopEditing,
                  ),
                if (owner && !editing)
                  IconButton(
                    tooltip: 'Change the set',
                    icon: const Icon(Icons.edit),
                    onPressed: () => setState(() => _editing = true),
                  ),
              ],
            ),
            body: _loading
                ? const Center(child: CircularProgressIndicator())
                : !editing && set != null
                ? _SetOverview(
                    set: set,
                    owner: owner,
                    scoreOf: _scores.getScore,
                    onPlay: _playFrom,
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _about(owner),
                      if (owner) ...[
                        const SizedBox(height: 24),
                        _poster(set),
                      ],
                      const SizedBox(height: 24),
                      _entries(set, owner),
                      const SizedBox(height: 24),
                      if (owner && _isStored) _picker(),
                      if (owner) ...[
                        const SizedBox(height: 24),
                        _sharing(),
                        const SizedBox(height: 32),
                        if (_isStored) DeleteSetButton(onPressed: _delete),
                      ],
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class const _SetOverview({
  required final ScoreSet set,
  required final bool owner,
  required final Score? Function(String scoreId) scoreOf,
  required final void Function(SetEntry entry) onPlay,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = set.entries;
    final description = set.description.trim();
    final running = <Widget>[
      if (description.isNotEmpty) ...[
        Text(description),
        const SizedBox(height: 16),
      ],
      if (entries.isNotEmpty) ...[
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => onPlay(entries.first),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Play from the start'),
          ),
        ),
        const SizedBox(height: 16),
      ],
      Text('Played in this order', style: theme.textTheme.titleMedium),
      const SizedBox(height: 4),
      if (entries.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            owner
                ? 'Nothing in this set yet. Change the set to add the scores'
                      ' that are played, or add them from the list of scores.'
                : 'Nothing in this set yet.',
          ),
        )
      else
        for (final (index, entry) in entries.indexed)
          _OverviewRow(
            position: index + 1,
            entry: entry,
            score: switch (entry.scoreId) {
              final scoreId? => scoreOf(scoreId),
              null => null,
            },
            onTap: () => onPlay(entry),
          ),
      if (owner && set.sharedWith.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text('Shared with', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(set.sharedWith.join(', ')),
      ],
    ];

    if (!set.hasPoster) {
      return ListView(padding: const EdgeInsets.all(16), children: running);
    }

    // A poster is upright, which on a screen wider than it is tall leaves
    // room beside it rather than under it: there it stands next to the
    // running order, and on a phone it heads the page, no taller than lets
    // the first songs show below it. Either way a tap holds it up on the
    // whole screen.
    Widget posterWithin(BoxConstraints bounds) => ConstrainedBox(
      constraints: bounds,
      child: AspectRatio(
        aspectRatio: posterAspectRatio,
        child: Material(
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => showSetPoster(context, set),
            child: SetPosterImage(set: set),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: posterWithin(const BoxConstraints(maxHeight: 360)),
              ),
              const SizedBox(height: 16),
              ...running,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
              child: posterWithin(
                BoxConstraints(
                  maxWidth: 320,
                  maxHeight: constraints.maxHeight - 32,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: running,
              ),
            ),
          ],
        );
      },
    );
  }
}

class const _OverviewRow({
  required final int position,
  required final SetEntry entry,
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
    final band = entry.transposition;
    final details = [
      if (entry.description.trim().isNotEmpty) entry.description.trim(),
      if (band != 0) 'band ${band > 0 ? '+' : ''}$band',
      if (capoFretForTransposition(band) case final fret?) 'capo $fret',
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: SizedBox(
          width: 28,
          child: Text('$position.', style: theme.textTheme.labelLarge),
        ),
        title: switch ((entry.scoreId, score)) {
          (_, final score?) => Text(score.title),
          (null, _) => Text('Played from paper', style: muted),
          (final scoreId?, _) => Tooltip(
            message: scoreId,
            child: Text('Not on this device yet', style: muted),
          ),
        },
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
              'This set is not on this device, and the server could not be'
              ' asked for it — or it has not been shared with you.',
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
  required final SetEntry entry,
  required final int index,
  required final int count,
  required final String setId,
  required final bool owner,
  required final Score? score,
  required final void Function(int position) onMove,
  required final void Function(String description) onDescription,
  required final void Function(int semitones) onBandTransposition,
  required final Future<void> Function() onRemove,
}) extends StatelessWidget {
  Future<void> _saveMyView(
    BuildContext context, {
    required int transposition,
    required List<String> hiddenParts,
  }) async {
    try {
      (await GetIt.I<SaveSetEntryView>()(
        SaveSetEntryViewParams(
          setId: setId,
          entryId: entry.id,
          transposition: transposition,
          hiddenParts: hiddenParts,
        ),
      )).orThrow();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          errorSnackBar('How you read this one could not be saved: $error'),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final read = entry.combinedTransposition;
    final sum = entry.transposition + entry.view.transposition;
    final capoFret = capoFretForTransposition(read);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('${index + 1}.', style: theme.textTheme.labelLarge),
                const SizedBox(width: 8),
                Expanded(
                  child: switch ((entry.scoreId, score)) {
                    (_, final score?) => Text(
                      score.title,
                      style: theme.textTheme.titleSmall,
                    ),
                    (null, _) => Text(
                      'Played from paper',
                      style: TextStyle(
                        color: theme.colorScheme.outline,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    (final scoreId?, _) => Tooltip(
                      message: scoreId,
                      child: Text(
                        'Not on this device yet',
                        style: TextStyle(
                          color: theme.colorScheme.outline,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  },
                ),
                OpenScoreButton(
                  onPressed: () => context.router.push(
                    SetEntryRoute(
                      setId: setId,
                      entryId: entry.id,
                      isPerforming: true,
                    ),
                  ),
                ),
                if (owner) ...[
                  MoveEntryUpButton(
                    onPressed: index == 0 ? null : () => onMove(index - 1),
                  ),
                  MoveEntryDownButton(
                    onPressed: index == count - 1
                        ? null
                        : () => onMove(index + 1),
                  ),
                  RemoveEntryButton(onPressed: onRemove),
                ],
              ],
            ),
            const SizedBox(height: 8),
            EntryDescriptionField(
              initialValue: entry.description,
              enabled: owner,
              onSubmitted: onDescription,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semitones(
                  label: 'band',
                  tooltip:
                      'The key the band plays this one in, counted in'
                      ' semitones from where it is written. Everyone sees this.',
                  value: entry.transposition,
                  enabled: owner,
                  onChanged: onBandTransposition,
                ),
                const Text('+'),
                Semitones(
                  label: 'me',
                  tooltip:
                      'How far you read it on top of the band, again in'
                      ' semitones. Only you see this.',
                  value: entry.view.transposition,
                  enabled: true,
                  onChanged: (semitones) => _saveMyView(
                    context,
                    transposition: semitones,
                    hiddenParts: entry.view.hiddenParts,
                  ),
                ),
                Tooltip(
                  message:
                      'What the two of them come to: the key this one opens'
                      ' at for you.',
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
                    onPressed: () => _saveMyView(
                      context,
                      transposition: entry.view.transposition,
                      hiddenParts: const [],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
